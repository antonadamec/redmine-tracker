import 'package:drift/drift.dart';

import '../data/database.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import '../redmine/redmine_client.dart';

/// Načítava moje záznamy z Redmine do lokálnej kópie. Do Redmine nič nepíše.
class SyncService {
  SyncService(this._db, {required this._now});
  final AppDatabase _db;
  final DateTime Function() _now;
  Future<void> _queue = Future.value();

  /// Načíta celé mesiace a nahradí nimi lokálnu kópiu.
  Future<void> syncMonths(RedmineClient client, Iterable<DateTime> months) {
    final wanted = {for (final m in months) monthOf(m)}.toList()..sort();
    final result = _queue.then((_) async {
      for (final month in wanted) {
        await _syncMonth(client, month);
      }
      await _fillIssueNames(client);
    });
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _syncMonth(RedmineClient client, DateTime month) async {
    // Čas pred stiahnutím: čo sa odošle počas neho, sa nesmie brať ako zmazané.
    final startedAt = _now();
    final last = addDays(addMonths(month, 1), -1);
    final rows = await client.myTimeEntries(month, last);
    await _db.transaction(() async {
      final sentMeanwhile = await (_db.select(
        _db.timeEntries,
      )..where((e) => e.sentAt.isBiggerOrEqualValue(startedAt))).get();
      final keep = [for (final e in sentMeanwhile) ?e.redmineId];
      await (_db.delete(_db.remoteEntries)..where(
            (r) =>
                r.day.isBetweenValues(isoDay(month), isoDay(last)) &
                r.id.isNotIn(keep),
          ))
          .go();
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.remoteEntries, rows.map(remoteRow));
      });
      await _db
          .into(_db.syncedMonths)
          .insertOnConflictUpdate(
            SyncedMonthsCompanion.insert(month: month, syncedAt: startedAt),
          );
    });
  }

  /// Záznamy času nesú len číslo úlohy, názvy sa dotiahnu zvlášť.
  Future<void> _fillIssueNames(RedmineClient client) async {
    final known = {for (final i in await _db.select(_db.issues).get()) i.id};
    final missing = {
      for (final r in await _db.select(_db.remoteEntries).get())
        if (r.issueId != null && !known.contains(r.issueId)) r.issueId!,
    };
    if (missing.isEmpty) return;
    for (final i in await client.issuesByIds(missing)) {
      await _db.rememberIssue(IssueRef(i.id, i.subject, i.project));
    }
  }
}

RemoteEntriesCompanion remoteRow(RedmineTime t) =>
    RemoteEntriesCompanion.insert(
      id: Value(t.id),
      issueId: Value(t.issueId),
      project: Value(t.project),
      activityId: Value(t.activityId),
      activityName: Value(t.activityName),
      comment: Value(t.comment),
      day: t.day,
      hours: t.hours,
    );
