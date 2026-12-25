import 'dart:math';

import 'package:drift/drift.dart';

import '../data/database.dart';
import '../domain/duplicates.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import '../redmine/redmine_client.dart';
import 'entry_service.dart';
import 'sync_service.dart';

class SubmitResult {
  int sent = 0, rejected = 0, verifying = 0, duplicates = 0;
  int get total => sent + rejected + verifying + duplicates;
  bool get ok => sent == total;
}

/// Jediné miesto, ktoré zapisuje čas do Redmine. Volá sa výhradne
/// z potvrdzovacieho okna.
class SubmitService {
  SubmitService(
    this._db,
    this._sync, {
    required this._now,
    this.verifyDelays = const [Duration(seconds: 3), Duration(seconds: 12)],
  });

  final AppDatabase _db;
  final SyncService _sync;
  final DateTime Function() _now;

  /// Kedy po nejasnom výsledku hľadať záznam v Redmine. Server mohol
  /// požiadavku ešte spracúvať, preto viac pokusov.
  final List<Duration> verifyDelays;
  bool _busy = false;

  /// Obsadí záznam pre toto zariadenie. false = medzitým ho zmenilo iné.
  Future<bool> Function(int id)? claim;

  /// Odošle vybrané záznamy po jednom. POST sa nikdy sám neopakuje.
  Future<SubmitResult> submit(RedmineClient client, Iterable<int> ids) async {
    if (_busy) throw const UserError('Odosielanie už prebieha.');
    _busy = true;
    try {
      final entries = <Entry>[];
      for (final id in ids.toSet()) {
        final e = await _db.entry(id);
        if (e == null || !e.status.editable) {
          throw const UserError('Niektorý záznam sa už nedá odoslať.');
        }
        if (e.running) throw const UserError('Najprv zastavte časovač.');
        if (e.issueId == IssueRef.none.id) {
          throw const UserError('Doplňte úlohu pri všetkých záznamoch.');
        }
        if (e.activityId == null) {
          throw const UserError('Doplňte aktivitu pri všetkých záznamoch.');
        }
        entries.add(e);
      }
      entries.sort((a, b) => a.startAt.compareTo(b.startAt));

      // Čerstvý stav z Redmine: odhalí duplicity a určí, čo tam už bolo.
      // Ak sa nenačíta, nič sa neodošle a záznamy ostanú, ako boli.
      await _sync.syncMonths(client, entries.map((e) => e.day));
      final duplicates = await unresolvedDuplicates(_db, _now());

      final result = SubmitResult();
      for (final e in entries) {
        if (duplicates.containsKey(e.id)) {
          result.duplicates++;
          continue;
        }
        switch (await _submitOne(client, e)) {
          case EntryStatus.sent:
            result.sent++;
          case EntryStatus.failed:
            result.rejected++;
          default:
            result.verifying++;
        }
      }
      return result;
    } finally {
      _busy = false;
    }
  }

  Future<EntryStatus> _submitOne(RedmineClient client, Entry e) async {
    final known = await _db.select(_db.remoteEntries).get();
    final after = known.fold(0, (m, r) => max(m, r.id));
    // Stav sa uloží pred POST. Keby appka spadla, po štarte sa záznam najprv
    // overí a neodošle sa druhý raz.
    await _write(
      e.id,
      TimeEntriesCompanion(
        status: const Value(EntryStatus.sending),
        submitAfterId: Value(after),
        error: const Value(null),
      ),
    );
    if (claim != null && !await claim!(e.id)) return EntryStatus.failed;
    try {
      final created = await client.createTimeEntry(
        issueId: e.issueId,
        day: e.day,
        hours: redmineHours(e.minutesAt(_now())),
        activityId: e.activityId!,
        comment: e.comment,
      );
      await _markSent(e.id, created);
      return EntryStatus.sent;
    } on RedmineException catch (error) {
      if (error.kind != RedmineErrorKind.uncertain) {
        await _write(
          e.id,
          TimeEntriesCompanion(
            status: const Value(EntryStatus.failed),
            error: Value(error.message),
          ),
        );
        return EntryStatus.failed;
      }
      await _write(
        e.id,
        const TimeEntriesCompanion(status: Value(EntryStatus.verifying)),
      );
      return verify(client, e.id);
    }
  }

  /// Zistí, či záznam po nejasnom odoslaní v Redmine vznikol.
  Future<EntryStatus> verify(RedmineClient client, int id) async {
    for (final delay in verifyDelays) {
      await Future<void>.delayed(delay);
      final e = await _db.entry(id);
      if (e == null || e.status != EntryStatus.verifying) {
        return e?.status ?? EntryStatus.failed;
      }
      final List<RedmineTime> rows;
      try {
        rows = await client.myTimeEntries(e.day, e.day);
      } on RedmineException {
        continue;
      }
      final linked = {
        for (final t in await _db.select(_db.timeEntries).get()) ?t.redmineId,
      };
      final hours = redmineHours(e.minutesAt(_now()));
      final found = rows
          .where(
            (r) =>
                r.id > (e.submitAfterId ?? 0) &&
                !linked.contains(r.id) &&
                r.issueId == e.issueId &&
                r.activityId == e.activityId &&
                (r.hours - hours).abs() < 0.011 &&
                r.comment.trim() == e.comment.trim(),
          )
          .firstOrNull;
      if (found != null) {
        await _markSent(id, found);
        return EntryStatus.sent;
      }
      if (delay == verifyDelays.last) {
        await _write(
          id,
          const TimeEntriesCompanion(
            status: Value(EntryStatus.failed),
            error: Value(
              'Redmine neodpovedal a záznam v ňom nevznikol. '
              'Môžete ho odoslať znova.',
            ),
          ),
        );
        return EntryStatus.failed;
      }
    }
    // Redmine sa nedá prečítať, ostáva „Overuje sa“.
    return EntryStatus.verifying;
  }

  /// Po štarte appky: čo sa odosielalo pri páde, treba overiť.
  Future<void> recoverInterrupted() =>
      (_db.update(
        _db.timeEntries,
      )..where((e) => e.status.equalsValue(EntryStatus.sending))).write(
        const TimeEntriesCompanion(status: Value(EntryStatus.verifying)),
      );

  Future<void> verifyAll(RedmineClient client) async {
    if (_busy) return;
    _busy = true;
    try {
      final open = await (_db.select(
        _db.timeEntries,
      )..where((e) => e.status.equalsValue(EntryStatus.verifying))).get();
      for (final e in open) {
        if (e.device != null && await _claimedRecently(e.uid)) continue;
        await verify(client, e.id);
      }
    } finally {
      _busy = false;
    }
  }

  /// Iné zariadenie môže záznam práve posielať, dostane na to čas.
  Future<bool> _claimedRecently(String uid) async {
    final base = await (_db.select(
      _db.syncBases,
    )..where((b) => b.uid.equals(uid))).getSingleOrNull();
    return base != null &&
        _now().millisecondsSinceEpoch - base.at <
            const Duration(minutes: 10).inMilliseconds;
  }

  Future<void> _markSent(int id, RedmineTime created) =>
      _db.transaction(() async {
        await _db
            .into(_db.remoteEntries)
            .insertOnConflictUpdate(remoteRow(created));
        await _write(
          id,
          TimeEntriesCompanion(
            status: const Value(EntryStatus.sent),
            redmineId: Value(created.id),
            sentAt: Value(_now()),
            error: const Value(null),
          ),
        );
      });

  Future<void> _write(int id, TimeEntriesCompanion c) =>
      (_db.update(_db.timeEntries)..where((e) => e.id.equals(id))).write(c);
}

/// Neodoslané záznamy, ktoré už asi sú v Redmine zapísané ručne.
Future<Map<int, int>> unresolvedDuplicates(AppDatabase db, DateTime now) async {
  final entries = await db.select(db.timeEntries).get();
  final linked = {for (final e in entries) ?e.redmineId};
  final pairs = await db.select(db.separatedPairs).get();
  return duplicatesOf(
    entries,
    (await db.select(db.remoteEntries).get()).where(
      (r) => !linked.contains(r.id),
    ),
    {for (final p in pairs) (p.entryId, p.remoteId)},
    now,
  );
}

Map<int, int> duplicatesOf(
  Iterable<Entry> entries,
  Iterable<RemoteEntry> unlinkedRemote,
  Set<(int, int)> separated,
  DateTime now,
) => findDuplicates(
  [
    for (final e in entries)
      if (e.status.editable && !e.running)
        TimeFacts(
          id: e.id,
          issueId: e.issueId,
          day: e.day,
          activityId: e.activityId,
          minutes: e.minutesAt(now),
        ),
  ],
  [
    for (final r in unlinkedRemote)
      if (r.issueId != null)
        TimeFacts(
          id: r.id,
          issueId: r.issueId!,
          day: r.day,
          activityId: r.activityId,
          minutes: r.minutes,
        ),
  ],
  separated: separated,
);
