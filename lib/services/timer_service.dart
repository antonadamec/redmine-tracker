import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../data/database.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import 'quiet_after_dispose.dart';

enum IdleChoice { resume, keep, discard }

enum SessionEvent { locked, unlocked, suspended, resumed }

/// Časovač zastavený pre nečinnosť, čaká sa na rozhodnutie používateľa.
class IdlePeriod {
  const IdlePeriod({
    required this.entryId,
    required this.issueId,
    required this.start,
    required this.since,
    this.returnedAt,
    this.parts = const [],
  });

  factory IdlePeriod.fromJson(Map<String, dynamic> j) => IdlePeriod(
    entryId: j['entry'] as int,
    issueId: j['issue'] as int,
    start: DateTime.fromMillisecondsSinceEpoch(j['start'] as int),
    since: DateTime.fromMillisecondsSinceEpoch(j['since'] as int),
    returnedAt: j['returned'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(j['returned'] as int),
    parts: [for (final id in j['parts'] as List? ?? const []) id as int],
  );

  final int entryId;
  final int issueId;
  final DateTime start;

  /// Posledná aktivita, tu časovač skončil.
  final DateTime since;

  /// Kedy sa používateľ vrátil. null = stále je preč.
  final DateTime? returnedAt;

  /// Časti po polnoci, ktoré pri zastavení pribudli k pôvodnému záznamu.
  final List<int> parts;

  IdlePeriod returned(DateTime at) => IdlePeriod(
    entryId: entryId,
    issueId: issueId,
    start: start,
    since: since,
    returnedAt: at,
    parts: parts,
  );

  Map<String, dynamic> toJson() => {
    'entry': entryId,
    'issue': issueId,
    'start': start.millisecondsSinceEpoch,
    'since': since.millisecondsSinceEpoch,
    'returned': returnedAt?.millisecondsSinceEpoch,
    'parts': parts,
  };
}

/// Jediný časovač appky. Celý stav je v databáze, takže prežije zatvorenie
/// aj pád. Do Redmine nikdy nič neposiela.
class TimerService extends ChangeNotifier with QuietAfterDispose {
  TimerService(this._db, {required this._now, required this._lastInput});

  static const _idleKey = 'timer.idle';
  static const _heartbeatKey = 'timer.heartbeat';

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Čas poslednej aktivity klávesnice alebo myši.
  final DateTime Function() _lastInput;

  Duration idleLimit = const Duration(minutes: 10);

  /// Či sa zamknutie, uspanie a hibernácia berú ako nečinnosť.
  bool awayCountsAsIdle = true;

  /// Prevezme novinky z iných zariadení skôr, než sa časovač zastaví pre
  /// nečinnosť. Používateľ mohol medzitým prejsť k inému počítaču.
  Future<void> Function()? beforeIdle;

  /// Zistená nečinnosť, ktorá čaká na [beforeIdle].
  ({int entry, DateTime since, bool checked})? _idling;

  Entry? _running;
  Entry? get running => _running;

  IdlePeriod? _idle;
  IdlePeriod? get idle => _idle;

  DateTime? _lockedAt, _suspendedAt, _lastTick, _lastActivity, _lastBeat;
  Future<void> _queue = Future.value();

  /// Operácie idú po jednej, aby sa nepobil tik so štartom alebo stopom.
  Future<T> _serial<T>(Future<T> Function() body) {
    final result = _queue.then((_) => body());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Zavolať raz po štarte appky.
  Future<void> restore() => _serial(() async {
    final now = _now();
    _running = await _db.runningEntry();
    final saved = await _db.pref(_idleKey);
    if (saved != null) {
      _idle = IdlePeriod.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    }
    final beat = int.tryParse(await _db.pref(_heartbeatKey) ?? '');
    final running = _running;
    _lastTick = now;
    _lastActivity = now;
    if (running != null && running.device == null && _idle == null) {
      // Čo sa dialo, kým appka nebežala, nevieme. Krátky výpadok
      // sa započíta, pri dlhom rozhodne používateľ.
      final seen = beat == null
          ? running.startAt
          : DateTime.fromMillisecondsSinceEpoch(beat);
      if (now.difference(seen) >= idleLimit) {
        await _stopForIdle(running, seen, returnedAt: now);
      } else {
        await _beat(now, now);
      }
    } else if (_idle != null && _idle!.returnedAt == null) {
      await _saveIdle(_idle!.returned(now));
    }
    notifyListeners();
  });

  /// Spustí časovač na úlohe. Predošlý zastaví. Ak už na nej beží, nechá ho.
  Future<void> start(
    IssueRef issue, {
    int? activityId,
    String activityName = '',
    String comment = '',
  }) => _serial(() async {
    await _db.transaction(() async {
      final now = _now();
      await _settleIdle(IdleChoice.discard);
      final current = await _db.runningEntry();
      if (current?.issueId == issue.id) return;
      if (current != null) await _finish(current, now);
      await _db.rememberIssue(issue, usedAt: now);
      await _insertRunning(
        issueId: issue.id,
        activityId: activityId,
        activityName: activityName,
        comment: comment,
        startAt: now,
      );
      await _beat(now, now);
    });
    await _reload();
  });

  /// Zastaví časovač. Vráti false, ak bol záznam kratší než pol minúty
  /// a preto sa neuložil.
  Future<bool> stop() => _serial(() async {
    final current = await _db.runningEntry();
    if (current == null) return true;
    final ids = await _db.transaction(() => _finish(current, _now()));
    await _reload();
    return ids.isNotEmpty;
  });

  /// Zastaví časovač v danom čase, lebo na inom zariadení začal neskorší.
  Future<void> stopAt(DateTime at) => _serial(() async {
    final current = await _db.runningEntry();
    if (current != null) await _db.transaction(() => _finish(current, at));
    await _reload();
  });

  /// Načíta stav po zmene z iného zariadenia.
  Future<void> refresh() => _serial(() async {
    final before = _running;
    final running = _running = await _db.runningEntry();
    final idle = _idle;
    if (running != null && idle != null) {
      // Pracuje sa ďalej na inom zariadení, niet o čom rozhodovať. Ak ide
      // o ten istý záznam, časti oddelené pri zastavení by sa rátali dvakrát.
      await _db.transaction(() async {
        if (idle.parts.isNotEmpty && running.startAt == idle.start) {
          await (_db.delete(
                _db.timeEntries,
              )..where((e) => e.id.isIn(idle.parts) & e.status.equals('draft')))
              .go();
        }
        await _saveIdle(null);
      });
    }
    if (before != running || idle != _idle) notifyListeners();
  });

  Future<void> resolveIdle(IdleChoice choice) => _serial(() async {
    await _db.transaction(() => _settleIdle(choice));
    await _reload();
  });

  /// Okamih odchodu je posledná aktivita pred zamknutím alebo uspaním, nie až
  /// samotné zamknutie, ktoré mohol spustiť šetrič.
  void onSessionEvent(SessionEvent event) {
    switch (event) {
      case SessionEvent.locked:
        _lockedAt ??= _lastInput();
      case SessionEvent.suspended:
        _suspendedAt ??= _lastInput();
      case SessionEvent.unlocked:
        unawaited(tick().then((_) => _lockedAt = null).then((_) => tick()));
      case SessionEvent.resumed:
        unawaited(tick().then((_) => _suspendedAt = null).then((_) => tick()));
    }
  }

  DateTime? get _awayAt {
    if (!awayCountsAsIdle) return null;
    final a = _lockedAt, b = _suspendedAt;
    if (a == null || b == null) return a ?? b;
    return a.isBefore(b) ? a : b;
  }

  /// Volá sa približne každú sekundu.
  Future<void> tick() => _serial(() async {
    final now = _now();
    final input = _lastInput();
    final away = _awayAt;
    var activity = away ?? input;

    // Dlhá medzera medzi tikmi znamená, že počítač spal. Windows po zobudení
    // hlási čerstvú aktivitu, platí teda tá spred uspania.
    final lastTick = _lastTick, lastActivity = _lastActivity;
    if (awayCountsAsIdle &&
        away == null &&
        lastTick != null &&
        lastActivity != null &&
        now.difference(lastTick) >= idleLimit) {
      activity = lastActivity;
    }
    _lastTick = now;

    final before = _running;
    _running = await _db.runningEntry();
    final running = _running;
    var changed = before != running;
    // Nečinnosť časovača z iného zariadenia sleduje to zariadenie.
    if (running != null && running.device == null && _idle == null) {
      final check = beforeIdle;
      var idling = _idling;
      if (idling != null && idling.entry != running.id) {
        idling = _idling = null;
      }
      final isIdle = now.difference(activity) >= idleLimit;
      if (idling != null && idling.checked || isIdle && check == null) {
        await _stopForIdle(running, idling?.since ?? activity);
        _idling = null;
        changed = true;
      } else if (idling == null && isIdle) {
        _idling = (entry: running.id, since: activity, checked: false);
        unawaited(
          check!().catchError((_) {}).whenComplete(() {
            final i = _idling;
            if (i != null) {
              _idling = (entry: i.entry, since: i.since, checked: true);
            }
          }),
        );
      } else if (idling == null) {
        final beat = _lastBeat;
        if (beat == null || now.difference(beat).inSeconds.abs() >= 30) {
          await _beat(now, activity);
        }
      }
    } else {
      _idling = null;
    }
    final idle = _idle;
    if (idle != null &&
        idle.returnedAt == null &&
        away == null &&
        input.isAfter(idle.since) &&
        now.difference(input) < const Duration(seconds: 5)) {
      await _saveIdle(idle.returned(now));
      changed = true;
    }
    _lastActivity = away ?? input;
    if (changed) notifyListeners();
  });

  Future<void> _reload() async {
    _running = await _db.runningEntry();
    notifyListeners();
  }

  Future<void> _beat(DateTime now, DateTime activity) async {
    _lastBeat = now;
    await _db.setPref(_heartbeatKey, '${activity.millisecondsSinceEpoch}');
  }

  Future<void> _saveIdle(IdlePeriod? idle) async {
    _idle = idle;
    await _db.setPref(_idleKey, idle == null ? null : jsonEncode(idle));
  }

  Future<void> _stopForIdle(
    Entry entry,
    DateTime since, {
    DateTime? returnedAt,
  }) async {
    final end = since.isBefore(entry.startAt) ? entry.startAt : since;
    await _db.transaction(() async {
      final ids = await _finish(entry, end, keepEmpty: true);
      // Platí od poslednej aktivity: kto pracoval ďalej na inom zariadení,
      // toho toto zastavenie neprebije.
      await (_db.update(
        _db.entryChanges,
      )..where((c) => c.uid.equals(entry.uid))).write(
        EntryChangesCompanion(changedAt: Value(end.millisecondsSinceEpoch)),
      );
      await _saveIdle(
        IdlePeriod(
          entryId: ids.last,
          issueId: entry.issueId,
          start: entry.startAt,
          since: end,
          returnedAt: returnedAt,
          parts: ids.sublist(1),
        ),
      );
    });
    _running = null;
  }

  Future<void> _settleIdle(IdleChoice wanted) async {
    final idle = _idle;
    if (idle == null) return;
    await _saveIdle(null);
    // Medzitým mohol začať časovač na inom zariadení, ten má prednosť.
    final choice = await _db.runningEntry() == null
        ? wanted
        : IdleChoice.discard;
    final now = _now();
    final entry = await _db.entry(idle.entryId);
    final editable = entry != null && entry.status.editable;

    if (choice == IdleChoice.keep) {
      if (editable) {
        await (_db.update(_db.timeEntries)..where((e) => e.id.equals(entry.id)))
            .write(const TimeEntriesCompanion(endAt: Value(null)));
      } else {
        await _insertRunning(
          issueId: idle.issueId,
          activityId: entry?.activityId,
          activityName: entry?.activityName ?? '',
          comment: entry?.comment ?? '',
          startAt: idle.since,
        );
      }
      await _beat(now, now);
      return;
    }
    if (editable && entry.minutesAt(now) == 0) {
      await (_db.delete(
        _db.timeEntries,
      )..where((e) => e.id.equals(entry.id))).go();
    }
    if (choice == IdleChoice.resume) {
      await _insertRunning(
        issueId: idle.issueId,
        activityId: entry?.activityId,
        activityName: entry?.activityName ?? '',
        comment: entry?.comment ?? '',
        startAt: idle.returnedAt ?? now,
      );
      await _beat(now, now);
    }
  }

  Future<int> _insertRunning({
    required int issueId,
    required int? activityId,
    required String activityName,
    required String comment,
    required DateTime startAt,
  }) => _db
      .into(_db.timeEntries)
      .insert(
        TimeEntriesCompanion.insert(
          issueId: issueId,
          activityId: Value(activityId),
          activityName: Value(activityName),
          comment: Value(comment),
          startAt: startAt,
        ),
      );

  /// Ukončí záznam na celé minúty a rozdelí ho cez polnoc, lebo Redmine
  /// záznam patrí k jednému dňu. Vráti ID častí, prvá je pôvodný záznam.
  /// Krátky omyl zmaže a nevráti nič.
  Future<List<int>> _finish(
    Entry entry,
    DateTime endExact, {
    bool keepEmpty = false,
  }) async {
    final start = truncateToMinute(entry.startAt);
    var end = truncateToMinute(endExact);
    if (!end.isAfter(start)) {
      end = start;
      if (!keepEmpty) {
        if (endExact.difference(entry.startAt).inSeconds < 30) {
          await (_db.delete(
            _db.timeEntries,
          )..where((e) => e.id.equals(entry.id))).go();
          return const [];
        }
        end = start.add(const Duration(minutes: 1));
      }
    }

    final cuts = <DateTime>[start];
    var midnight = startOfDay(addDays(dayOf(start), 1));
    while (midnight.isBefore(end)) {
      cuts.add(midnight);
      midnight = startOfDay(addDays(dayOf(midnight), 1));
    }
    cuts.add(end);

    await (_db.update(
      _db.timeEntries,
    )..where((e) => e.id.equals(entry.id))).write(
      TimeEntriesCompanion(startAt: Value(cuts[0]), endAt: Value(cuts[1])),
    );
    final ids = [entry.id];
    for (var i = 1; i < cuts.length - 1; i++) {
      ids.add(
        await _db
            .into(_db.timeEntries)
            .insert(
              TimeEntriesCompanion.insert(
                issueId: entry.issueId,
                activityId: Value(entry.activityId),
                activityName: Value(entry.activityName),
                comment: Value(entry.comment),
                startAt: cuts[i],
                endAt: Value(cuts[i + 1]),
              ),
            ),
      );
    }
    return ids;
  }
}
