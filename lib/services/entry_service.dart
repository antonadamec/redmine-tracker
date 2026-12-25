import 'package:drift/drift.dart';

import '../data/database.dart';
import '../domain/format.dart';
import '../domain/models.dart';

/// Chyba, ktorú možno rovno ukázať používateľovi.
class UserError implements Exception {
  const UserError(this.message);
  final String message;
  @override
  String toString() => message;
}

const _lockedMessage = 'Záznam už je v Redmine a nedá sa zmeniť.';

/// Ručné úpravy lokálnych záznamov.
class EntryService {
  EntryService(this._db, {required this._now});
  final AppDatabase _db;
  final DateTime Function() _now;

  Future<Entry> _editable(int id) async {
    final e = await _db.entry(id);
    if (e == null) throw const UserError('Záznam už neexistuje.');
    if (e.status == EntryStatus.sent) throw const UserError(_lockedMessage);
    if (!e.status.editable) {
      throw const UserError('Záznam sa práve odosiela alebo overuje.');
    }
    return e;
  }

  void _checkRange(DateTime start, DateTime? end) {
    if (end == null) {
      if (start.isAfter(_now())) {
        throw const UserError('Bežiaci záznam nemôže začínať v budúcnosti.');
      }
      return;
    }
    if (!end.isAfter(start)) {
      throw const UserError('Koniec musí byť po začiatku.');
    }
    if (!end.isBefore(
      startOfDay(addDays(dayOf(start), 1))
          .add(Duration(hours: start.hour, minutes: start.minute)),
    )) {
      throw const UserError('Záznam musí byť kratší ako 24 hodín.');
    }
  }

  /// Redmine pozná len deň a trvanie, čas cez polnoc sa preto uloží ako dva
  /// záznamy. Vráti ID prvého.
  Future<int> add({
    required IssueRef issue,
    required DateTime start,
    required DateTime end,
    int? activityId,
    String activityName = '',
    String comment = '',
  }) => _db.transaction(() async {
    _checkRange(start, end);
    await _db.rememberIssue(issue, usedAt: _now());
    final midnight = startOfDay(addDays(dayOf(start), 1));
    if (end.isAfter(midnight)) {
      final id = await add(
        issue: issue,
        start: start,
        end: midnight,
        activityId: activityId,
        activityName: activityName,
        comment: comment,
      );
      await add(
        issue: issue,
        start: midnight,
        end: end,
        activityId: activityId,
        activityName: activityName,
        comment: comment,
      );
      return id;
    }
    return _db
        .into(_db.timeEntries)
        .insert(
          TimeEntriesCompanion.insert(
            issueId: issue.id,
            activityId: Value(activityId),
            activityName: Value(activityName),
            comment: Value(comment.trim()),
            startAt: start,
            endAt: Value(end),
          ),
        );
  });

  /// [end] null je povolené len pri bežiacom zázname. Časť po polnoci sa
  /// uloží ako nový záznam.
  Future<void> update(
    int id, {
    required IssueRef issue,
    required DateTime start,
    required DateTime? end,
    int? activityId,
    String activityName = '',
    String comment = '',
  }) => _db.transaction(() async {
    final e = await _editable(id);
    if (e.running != (end == null)) {
      throw const UserError('Časovač medzitým zmenil stav, skúste to znova.');
    }
    _checkRange(start, end);
    await _db.rememberIssue(issue);
    final midnight = startOfDay(addDays(dayOf(start), 1));
    final overnight = end != null && end.isAfter(midnight);
    await (_db.update(_db.timeEntries)..where((t) => t.id.equals(id))).write(
      TimeEntriesCompanion(
        issueId: Value(issue.id),
        activityId: Value(activityId),
        activityName: Value(activityName),
        comment: Value(comment.trim()),
        startAt: Value(start),
        endAt: Value(overnight ? midnight : end),
        status: const Value(EntryStatus.draft),
        error: const Value(null),
      ),
    );
    if (overnight) {
      await add(
        issue: issue,
        start: midnight,
        end: end,
        activityId: activityId,
        activityName: activityName,
        comment: comment,
      );
    }
    // Rozhodnutie o duplicite platilo pre pôvodné údaje.
    if (e.issueId != issue.id || e.day != dayOf(start)) {
      await (_db.delete(
        _db.separatedPairs,
      )..where((p) => p.entryId.equals(id))).go();
    }
  });

  Future<void> split(
    int id,
    DateTime at, {
    required (IssueRef, String) first,
    required (IssueRef, String) second,
  }) => _db.transaction(() async {
    final e = await _editable(id);
    final end = e.endAt;
    if (end == null) throw const UserError('Najprv zastavte časovač.');
    if (!at.isAfter(e.startAt) || !at.isBefore(end)) {
      throw UserError(
        'Čas rozdelenia musí byť medzi ${clock(e.startAt)} a ${clock(end)}.',
      );
    }
    await update(
      id,
      issue: first.$1,
      start: e.startAt,
      end: at,
      activityId: e.activityId,
      activityName: e.activityName,
      comment: first.$2,
    );
    await add(
      issue: second.$1,
      start: at,
      end: end,
      activityId: e.activityId,
      activityName: e.activityName,
      comment: second.$2,
    );
  });

  /// Zlúči záznamy tej istej úlohy v jednom dni. Trvanie je súčet, prestávky
  /// medzi záznamami sa nezapočítajú.
  Future<void> merge(Iterable<int> ids) => _db.transaction(() async {
    final all = [for (final id in ids) await _editable(id)]
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    if (all.length < 2) throw const UserError('Vyberte aspoň dva záznamy.');
    final first = all.first;
    if (all.any((e) => e.running)) {
      throw const UserError('Najprv zastavte časovač.');
    }
    if (all.any((e) => e.issueId != first.issueId || e.day != first.day)) {
      throw const UserError(
        'Zlúčiť sa dajú len záznamy tej istej úlohy v jednom dni.',
      );
    }
    if (all.any((e) => e.activityId != first.activityId)) {
      throw const UserError(
        'Záznamy majú rôzne aktivity, najprv ich zjednoťte.',
      );
    }
    final minutes = all.fold(0, (s, e) => s + e.minutesAt(_now()));
    final comments = <String>{
      for (final e in all)
        if (e.comment.isNotEmpty) e.comment,
    };
    // Súčet prekryvov by mohol pretiecť cez polnoc, vtedy sa posunie začiatok.
    var start = first.startAt;
    var end = start.add(Duration(minutes: minutes));
    final midnight = startOfDay(addDays(first.day, 1));
    if (end.isAfter(midnight)) {
      end = midnight;
      start = end.subtract(Duration(minutes: minutes));
      if (dayOf(start) != first.day) {
        throw const UserError('Spolu by mali viac ako 24 hodín.');
      }
    }
    for (final e in all.skip(1)) {
      await delete([e.id]);
    }
    await (_db.update(
      _db.timeEntries,
    )..where((t) => t.id.equals(first.id))).write(
      TimeEntriesCompanion(
        startAt: Value(start),
        endAt: Value(end),
        comment: Value(comments.join('; ')),
        status: const Value(EntryStatus.draft),
        error: const Value(null),
      ),
    );
  });

  Future<void> delete(Iterable<int> ids) => _db.transaction(() async {
    for (final id in ids) {
      await _editable(id);
      await (_db.delete(_db.timeEntries)..where((t) => t.id.equals(id))).go();
    }
  });

  /// Draft a záznam z Redmine sú ten istý čas: spáruje ich a draft uzamkne.
  Future<void> linkToRemote(int id, int remoteId) => _db.transaction(() async {
    await _editable(id);
    await (_db.update(_db.timeEntries)..where((t) => t.id.equals(id))).write(
      TimeEntriesCompanion(
        status: const Value(EntryStatus.sent),
        redmineId: Value(remoteId),
        sentAt: Value(_now()),
        error: const Value(null),
      ),
    );
  });

  /// Sú to dva rôzne záznamy, draft sa bude dať odoslať.
  Future<void> markSeparate(int id, int remoteId) => _db
      .into(_db.separatedPairs)
      .insertOnConflictUpdate(
        SeparatedPairsCompanion.insert(entryId: id, remoteId: remoteId),
      );
}
