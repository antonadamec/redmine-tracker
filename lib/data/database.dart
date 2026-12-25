import 'dart:math';

import 'package:drift/drift.dart';

import '../domain/format.dart';
import '../domain/models.dart';

part 'database.g.dart';

/// Kalendárny deň uložený ako text `2026-12-16`.
class DayConverter extends TypeConverter<DateTime, String> {
  const DayConverter();
  @override
  DateTime fromSql(String fromDb) => parseIsoDay(fromDb);
  @override
  String toSql(DateTime value) => isoDay(value);
}

/// Úlohy, ktoré appka už videla (názvy, obľúbené, naposledy použité).
@DataClassName('CachedIssue')
class Issues extends Table {
  IntColumn get id => integer()();
  TextColumn get subject => text()();
  TextColumn get project => text().withDefault(const Constant(''))();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

final _random = Random.secure();

/// Náhodné globálne ID, rovnaké pre záznam vo všetkých inštaláciách appky.
String newUid() => [
  for (var i = 0; i < 16; i++)
    _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
].join();

/// Záznamy natrackované v appke. Kým nie sú odoslané, existujú len tu.
@DataClassName('Entry')
class TimeEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uid => text().unique().clientDefault(newUid)();

  /// 0 = zatiaľ bez úlohy, taký záznam sa nedá odoslať
  IntColumn get issueId => integer()();
  IntColumn get activityId => integer().nullable()();
  TextColumn get activityName => text().withDefault(const Constant(''))();
  TextColumn get comment => text().withDefault(const Constant(''))();
  DateTimeColumn get startAt => dateTime()();

  /// null = časovač práve beží
  DateTimeColumn get endAt => dateTime().nullable()();
  TextColumn get status =>
      textEnum<EntryStatus>().withDefault(const Constant('draft'))();
  IntColumn get redmineId => integer().nullable().unique()();
  TextColumn get error => text().nullable()();

  /// Najvyššie známe ID v Redmine tesne pred odoslaním. Pri timeoute sa hľadá
  /// len medzi novšími záznamami.
  IntColumn get submitAfterId => integer().nullable()();
  DateTimeColumn get sentAt => dateTime().nullable()();

  /// Názov iného zariadenia, na ktorom záznam beží alebo sa odosiela.
  TextColumn get device => text().nullable()();
}

/// Zmeny záznamov vrátane zmazaných, ktoré ešte nie sú vo Firebase. Plnia ju
/// triggery, synchronizácia z nej odoberá.
class EntryChanges extends Table {
  TextColumn get uid => text()();

  /// Milisekundy od roku 1970, UTC.
  IntColumn get changedAt => integer()();
  BoolColumn get deleted => boolean()();

  @override
  Set<Column> get primaryKey => {uid};
}

/// Verzia záznamu vo Firebase, z ktorej vychádza ten lokálny.
@DataClassName('SyncBase')
class SyncBases extends Table {
  TextColumn get uid => text()();

  /// Čas zápisu na serveri, milisekundy od roku 1970.
  IntColumn get at => integer()();

  @override
  Set<Column> get primaryKey => {uid};
}

/// Kópia mojich záznamov z Redmine, len na čítanie.
@DataClassName('RemoteEntry')
class RemoteEntries extends Table {
  IntColumn get id => integer()();
  IntColumn get issueId => integer().nullable()();
  TextColumn get project => text().withDefault(const Constant(''))();
  IntColumn get activityId => integer().nullable()();
  TextColumn get activityName => text().withDefault(const Constant(''))();
  TextColumn get comment => text().withDefault(const Constant(''))();
  TextColumn get day => text().map(const DayConverter())();
  RealColumn get hours => real()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Kedy sa naposledy načítal ktorý mesiac z Redmine.
class SyncedMonths extends Table {
  TextColumn get month => text().map(const DayConverter())();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {month};
}

/// Dvojice, pri ktorých používateľ rozhodol, že nejde o duplicitu.
class SeparatedPairs extends Table {
  IntColumn get entryId =>
      integer().references(TimeEntries, #id, onDelete: KeyAction.cascade)();
  IntColumn get remoteId => integer()();

  @override
  Set<Column> get primaryKey => {entryId, remoteId};
}

class AbsenceTypes extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Rovnaké vo všetkých inštaláciách, predvolené typy majú `1` až `6`.
  TextColumn get uid => text().clientDefault(newUid)();
  TextColumn get name => text()();
  TextColumn get effect => textEnum<AbsenceEffect>()();

  /// Úloha v Redmine, do ktorej sa neprítomnosť zapisuje. null = len lokálne.
  IntColumn get issueId => integer().nullable()();
}

/// Neprítomnosť na jeden deň. Viac dní = viac riadkov.
class Absences extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get typeId => integer().references(AbsenceTypes, #id)();
  TextColumn get day => text().map(const DayConverter())();

  /// null = celý deň
  IntColumn get minutes => integer().nullable()();

  /// Minúty od polnoci, len informatívne.
  IntColumn get fromMinute => integer().nullable()();

  /// null = podľa typu
  TextColumn get effect => textEnum<AbsenceEffect>().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// Rozvrh denného fondu platný od daného dňa.
@DataClassName('FundVersion')
class FundVersions extends Table {
  TextColumn get validFrom => text().map(const DayConverter())();
  IntColumn get mon => integer()();
  IntColumn get tue => integer()();
  IntColumn get wed => integer()();
  IntColumn get thu => integer()();
  IntColumn get fri => integer()();
  IntColumn get sat => integer()();
  IntColumn get sun => integer()();

  @override
  Set<Column> get primaryKey => {validFrom};
}

/// Vlastné dni voľna nad rámec štátnych sviatkov.
class CustomHolidays extends Table {
  TextColumn get day => text().map(const DayConverter())();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {day};
}

/// Nastavenia. API kľúč sem nepatrí, ten je v zabezpečenom úložisku.
class Prefs extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Spoločné nastavenia tak, ako boli naposledy zosynchronizované. Čo sa od
/// nich líši, zmenilo sa tu a má sa poslať.
@DataClassName('SharedValue')
class SharedValues extends Table {
  TextColumn get key => text()();

  /// JSON, null = zmazané.
  TextColumn get value => text().nullable()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Issues,
    TimeEntries,
    EntryChanges,
    SyncBases,
    RemoteEntries,
    SyncedMonths,
    SeparatedPairs,
    AbsenceTypes,
    Absences,
    FundVersions,
    CustomHolidays,
    Prefs,
    SharedValues,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: _create,
    onUpgrade: (m, from, _) async {
      if (from < 2) {
        await m.createTable(syncBases);
        await m.addColumn(timeEntries, timeEntries.device);
      }
      if (from < 3) {
        await m.addColumn(absenceTypes, absenceTypes.issueId);
      }
      if (from < 4) {
        await m.createTable(sharedValues);
        const random = 'lower(hex(randomblob(16)))';
        await m.alterTable(
          TableMigration(
            absenceTypes,
            newColumns: [absenceTypes.uid],
            columnTransformer: {
              absenceTypes.uid: const CustomExpression<String>(
                'CASE WHEN id <= 6 THEN CAST(id AS TEXT) ELSE $random END',
              ),
            },
          ),
        );
        await m.alterTable(
          TableMigration(
            absences,
            newColumns: [absences.uid],
            columnTransformer: {
              absences.uid: const CustomExpression<String>(random),
            },
          ),
        );
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );

  Future<void> _create(Migrator m) async {
    await m.createAll();
    // Naraz môže bežať len jeden časovač.
    await customStatement(
      'CREATE UNIQUE INDEX one_running_timer ON time_entries '
      '((end_at IS NULL)) WHERE end_at IS NULL',
    );
    // Zámok po odoslaní drží priamo databáza, nielen obrazovky.
    for (final op in ['UPDATE', 'DELETE']) {
      await customStatement(
        'CREATE TRIGGER sent_entry_${op.toLowerCase()} '
        'BEFORE $op ON time_entries '
        "WHEN OLD.status = 'sent' "
        "BEGIN SELECT RAISE(ABORT, 'Odoslaný záznam je uzamknutý'); END",
      );
    }
    for (final (op, row) in [
      ('INSERT', 'NEW'),
      ('UPDATE', 'NEW'),
      ('DELETE', 'OLD'),
    ]) {
      await customStatement(
        'CREATE TRIGGER entry_change_${op.toLowerCase()} '
        'AFTER $op ON time_entries BEGIN '
        'INSERT OR REPLACE INTO entry_changes (uid, changed_at, deleted) '
        "VALUES ($row.uid, CAST((julianday('now') - 2440587.5) * 86400000 "
        "AS INTEGER), ${op == 'DELETE' ? 1 : 0}); END",
      );
    }
    await into(fundVersions).insert(
      FundVersionsCompanion.insert(
        validFrom: DateTime.utc(2000),
        mon: 480,
        tue: 480,
        wed: 480,
        thu: 480,
        fri: 480,
        sat: 0,
        sun: 0,
      ),
    );
    for (final (i, (name, effect)) in const [
      ('Dovolenka', AbsenceEffect.worked),
      ('Lekár', AbsenceEffect.worked),
      ('Sprevádzanie k lekárovi', AbsenceEffect.worked),
      ('PN a OČR', AbsenceEffect.reducesFund),
      ('Neplatené voľno', AbsenceEffect.reducesFund),
      ('Náhradné voľno za nadčas', AbsenceEffect.fromBalance),
    ].indexed) {
      await into(absenceTypes).insert(
        AbsenceTypesCompanion.insert(
          uid: Value('${i + 1}'),
          name: name,
          effect: effect,
        ),
      );
    }
  }

  /// Zmaže všetko a začne ako nová databáza. Pri odhlásení z firemného
  /// servera, údaje ostávajú na ňom.
  Future<void> erase() async {
    // Mimo transakcie, v nej tieto nastavenia neplatia.
    await customStatement('PRAGMA foreign_keys = OFF');
    await customStatement('PRAGMA secure_delete = ON');
    await transaction(() async {
      final tables = await customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%'",
      ).get();
      for (final t in tables) {
        await customStatement('DROP TABLE "${t.read<String>('name')}"');
      }
      await _create(createMigrator());
    });
    await customStatement('VACUUM');
    await customStatement('PRAGMA foreign_keys = ON');
    notifyUpdates({for (final t in allTables) TableUpdate.onTable(t)});
  }

  Future<String?> pref(String key) async => (await (select(
    prefs,
  )..where((p) => p.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setPref(String key, String? value) => value == null
      ? (delete(prefs)..where((p) => p.key.equals(key))).go()
      : into(
          prefs,
        ).insertOnConflictUpdate(PrefsCompanion.insert(key: key, value: value));

  Future<Entry?> entry(int id) =>
      (select(timeEntries)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<Entry?> runningEntry() =>
      (select(timeEntries)..where((e) => e.endAt.isNull())).getSingleOrNull();

  /// Uloží názov úlohy, obľúbené a posledné použitie nechá tak.
  Future<void> rememberIssue(IssueRef issue, {DateTime? usedAt}) async {
    if (issue.isNone) return;
    await into(issues).insert(
      IssuesCompanion.insert(
        id: Value(issue.id),
        subject: issue.subject,
        project: Value(issue.project),
        lastUsedAt: Value(usedAt),
      ),
      onConflict: DoUpdate(
        (_) => IssuesCompanion(
          subject: Value(issue.subject),
          project: Value(issue.project),
          lastUsedAt: usedAt == null ? const Value.absent() : Value(usedAt),
        ),
      ),
    );
  }
}

extension EntryFacts on Entry {
  DateTime get day => dayOf(startAt);
  bool get running => endAt == null;
  int minutesAt(DateTime now) {
    final m = (endAt ?? now).difference(startAt).inMinutes;
    return m < 0 ? 0 : m;
  }
}

extension RemoteFacts on RemoteEntry {
  int get minutes => (hours * 60).round();
}

extension FundFacts on FundVersion {
  List<int> get week => [mon, tue, wed, thu, fri, sat, sun];
}
