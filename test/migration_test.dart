import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';

void main() {
  test('databáza z verzie 0.0.1 sa prevedie aj so záznamami', () async {
    final dir = await Directory.systemTemp.createTemp('tracker');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/tracker.sqlite');
    Future<void> insert(AppDatabase db) => db
        .into(db.timeEntries)
        .insert(
          TimeEntriesCompanion.insert(
            issueId: 101,
            startAt: DateTime(2026, 12, 16, 9),
            endAt: Value(DateTime(2026, 12, 16, 10)),
          ),
        );

    final old = AppDatabase(NativeDatabase(file));
    await insert(old);
    await old
        .into(old.absences)
        .insert(
          AbsencesCompanion.insert(typeId: 2, day: DateTime.utc(2026, 12, 15)),
        );
    for (final sql in [
      'DROP TABLE sync_bases',
      'DROP TABLE shared_values',
      'ALTER TABLE absence_types DROP COLUMN issue_id',
      'ALTER TABLE absence_types DROP COLUMN uid',
      'ALTER TABLE absences DROP COLUMN uid',
      'ALTER TABLE time_entries DROP COLUMN device',
      'PRAGMA user_version = 1',
    ]) {
      await old.customStatement(sql);
    }
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.select(db.timeEntries).get(), hasLength(1));
    expect((await db.select(db.timeEntries).getSingle()).device, isNull);
    await insert(db);
    expect(await db.select(db.entryChanges).get(), hasLength(2));
    expect(await db.select(db.syncBases).get(), isEmpty);
    expect((await db.select(db.absenceTypes).get()).first.issueId, isNull);
    expect((await db.select(db.absenceTypes).get()).map((t) => t.uid), [
      for (var i = 1; i <= 6; i++) '$i',
    ]);
    final absence = await db.select(db.absences).getSingle();
    expect(absence.uid, hasLength(32));
    expect(absence.typeId, 2);
  });
}
