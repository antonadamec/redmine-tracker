import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/firebase/firebase_client.dart';
import 'package:redmine_tracker/firebase/firebase_store.dart';
import 'package:redmine_tracker/redmine/redmine_client.dart';
import 'package:redmine_tracker/services/device_sync.dart';
import 'package:redmine_tracker/services/entry_service.dart';
import 'package:redmine_tracker/services/submit_service.dart';
import 'package:redmine_tracker/services/sync_service.dart';
import 'package:redmine_tracker/services/timer_service.dart';

import 'fake_firebase.dart';
import 'helpers.dart';

/// Jedna inštalácia appky s vlastnou databázou.
class Device {
  Device(this.name, TestFirebase firebase, FakeRedmine redmine, this.clock)
    : client = FirebaseClient(
        databaseUrl: firebase.url,
        apiKey: 'test',
        hosts: firebase.hosts,
        httpClient: firebase.client(),
      ),
      redmine = RedmineClient(
        baseUrl: 'https://redmine.example.com',
        apiKey: 'test-key',
        httpClient: redmine.client(),
        timeout: const Duration(milliseconds: 300),
      ) {
    timer = TimerService(db, now: clock, lastInput: () => lastInput ?? clock());
    entries = EntryService(db, now: clock);
    sync = DeviceSync(
      db,
      timer,
      FirebaseStore(client),
      deviceId: name,
      deviceName: name,
    );
    submitter = SubmitService(
      db,
      SyncService(db, now: clock),
      now: clock,
      verifyDelays: const [Duration.zero],
    )..claim = sync.claim;
  }
  final String name;
  final DateTime Function() clock;

  /// null = používateľ práve pracuje
  DateTime? lastInput;
  final db = memoryDb();
  final FirebaseClient client;
  final RedmineClient redmine;
  late final TimerService timer;
  late final EntryService entries;
  late final DeviceSync sync;
  late final SubmitService submitter;

  Future<void> login(String email) async {
    await client.signIn(email, 'tajne-heslo');
    await sync.check();
    await timer.restore();
  }

  Future<List<Entry>> get all => (db.select(
    db.timeEntries,
  )..orderBy([(e) => OrderingTerm(expression: e.startAt)])).get();
  Future<Entry> get only async => (await all).single;
}

void main() {
  late TestFirebase firebase;
  late FakeRedmine redmine;
  late Device a, b;
  late String email;
  var now = DateTime(2026, 12, 16, 15);
  final random = Random();

  Future<int> add(Device d, {int from = 9, String comment = 'práca'}) =>
      d.entries.add(
        issue: issueA,
        start: DateTime(2026, 12, 16, from),
        end: DateTime(2026, 12, 16, from + 1),
        activityId: 9,
        activityName: 'Vývoj',
        comment: comment,
      );
  Future<void> edit(Device d, String comment) async {
    // Milisekundy medzi zmenami, aby bolo jasné, ktorá je neskoršia.
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final e = await d.only;
    await d.entries.update(
      e.id,
      issue: issueA,
      start: e.startAt,
      end: e.endAt,
      activityId: e.activityId,
      activityName: e.activityName,
      comment: comment,
    );
  }

  Future<void> both([int rounds = 2]) async {
    for (var i = 0; i < rounds; i++) {
      await a.sync.sync();
      await b.sync.sync();
    }
  }

  setUp(() async {
    now = DateTime(2026, 12, 16, 15);
    firebase = TestFirebase();
    redmine = FakeRedmine();
    email = 'u${random.nextInt(1 << 32)}@example.com';
    await firebase.addUser(email, 'tajne-heslo');
    a = Device('A', firebase, redmine, () => now);
    b = Device('B', firebase, redmine, () => now);
    await a.login(email);
    await b.login(email);
  });
  tearDown(() async {
    await a.db.close();
    await b.db.close();
  });

  test('nový, upravený aj zmazaný záznam príde na druhé zariadenie', () async {
    final id = await add(a);
    await both();
    final copy = await b.only;
    expect(copy.issueId, issueA.id);
    expect(copy.comment, 'práca');
    expect(copy.activityName, 'Vývoj');
    expect(copy.startAt, DateTime(2026, 12, 16, 9));
    expect(copy.endAt, DateTime(2026, 12, 16, 10));
    expect(
      (await b.db.select(b.db.issues).get()).single.subject,
      issueA.subject,
    );

    await edit(b, 'opravené');
    await both();
    expect((await a.only).comment, 'opravené');

    await a.entries.delete([id]);
    await both();
    expect(await b.all, isEmpty);
    expect(await a.sync.hasChanges || await b.sync.hasChanges, isFalse);
  });

  test('záznamy spred zapnutia synchronizácie sa pošlú všetky', () async {
    final c = Device('C', firebase, redmine, () => now);
    addTearDown(c.db.close);
    for (var h = 1; h < 8; h++) {
      await add(c, from: h);
    }
    // Prvé pripojenie po tom, ako sa zoznam zmien stratil.
    await c.db.delete(c.db.entryChanges).go();
    await c.login(email);
    await c.sync.sync();
    await a.sync.sync();
    expect(await a.all, hasLength(7));
  });

  test('úprava na oboch zariadeniach: platí neskoršia', () async {
    await add(a);
    await both();
    await edit(a, 'staršia');
    await edit(b, 'novšia');
    await both(3);
    expect((await a.only).comment, 'novšia');
    expect((await b.only).comment, 'novšia');

    await edit(b, 'staršia 2');
    await edit(a, 'novšia 2');
    await a.sync.sync();
    await both();
    expect((await a.only).comment, 'novšia 2');
    expect((await b.only).comment, 'novšia 2');
  });

  test('úprava vyhrá nad zmazaním, čas sa nestratí', () async {
    final id = await add(a);
    await both();
    await edit(b, 'ešte treba');
    await a.entries.delete([id]);
    await both(3);
    expect((await a.only).comment, 'ešte treba');
    expect((await b.only).comment, 'ešte treba');

    await edit(a, 'znova');
    await b.entries.delete([(await b.only).id]);
    await b.sync.sync();
    await both(3);
    expect((await a.only).comment, 'znova');
    expect((await b.only).comment, 'znova');
  });

  test('odoslaný záznam je uzamknutý aj na druhom zariadení', () async {
    final id = await add(a);
    await both();
    final result = await a.submitter.submit(a.redmine, [id]);
    expect(result.sent, 1);
    await edit(b, 'neskorá úprava');
    await both(3);
    final e = await b.only;
    expect(e.status, EntryStatus.sent);
    expect(e.redmineId, (await a.only).redmineId);
    expect(e.comment, 'práca');
    expect(redmine.posts, hasLength(1));
  });

  test('ten istý záznam neodošlú dve zariadenia', () async {
    await add(a);
    await both();
    // Obe naraz, B ešte nevie, že A už odosiela.
    final results = await Future.wait([
      a.submitter.submit(a.redmine, [(await a.only).id]),
      b.submitter.submit(b.redmine, [(await b.only).id]),
    ]);
    expect(redmine.posts, hasLength(1));
    expect(results.where((r) => r.sent == 1), hasLength(1));
    await both(3);
    expect((await a.only).status, EntryStatus.sent);
    expect((await b.only).status, EntryStatus.sent);
  });

  test('rozbehnuté odosielanie z iného zariadenia sa neoveruje hneď', () async {
    now = DateTime.now();
    final id = await add(a);
    await both();
    await (a.db.update(a.db.timeEntries)..where((e) => e.id.equals(id))).write(
      const TimeEntriesCompanion(status: Value(EntryStatus.sending)),
    );
    await a.sync.sync();
    await b.sync.sync();
    expect((await b.only).status, EntryStatus.verifying);
    expect((await b.only).device, 'A');
    await expectLater(b.entries.delete([(await b.only).id]), throwsA(anything));
    if (firebase is FakeFirebase) return; // Hodiny servera sú vymyslené.
    await b.submitter.verifyAll(b.redmine);
    expect((await b.only).status, EntryStatus.verifying);
    now = now.add(const Duration(minutes: 11));
    await b.submitter.verifyAll(b.redmine);
    expect((await b.only).status, EntryStatus.failed);
  });

  test('časovač beží naraz len jeden a dá sa zastaviť odinakiaľ', () async {
    await a.timer.start(issueA);
    await both();
    expect(b.timer.running?.issueId, issueA.id);
    expect(b.timer.running?.device, 'A');
    expect(a.timer.running?.device, isNull);

    // Nečinnosť na B časovač zo zariadenia A nezastaví.
    now = now.add(const Duration(minutes: 30));
    await b.timer.tick();
    expect(b.timer.running, isNotNull);

    await b.timer.start(issueB);
    await both();
    expect(a.timer.running?.issueId, issueB.id);
    expect(b.timer.running?.issueId, issueB.id);
    expect((await a.all).first.endAt, now);
    expect(await a.all, hasLength(2));

    await a.timer.stop();
    await both();
    expect(b.timer.running, isNull);
    expect(await b.all, hasLength(await a.all.then((l) => l.length)));
  });

  test('dva časovače spustené bez spojenia: ostane neskorší', () async {
    await a.timer.start(issueA);
    now = now.add(const Duration(minutes: 20));
    await b.timer.start(issueB);
    await both(3);
    for (final d in [a, b]) {
      expect(d.timer.running?.issueId, issueB.id, reason: d.name);
      final all = await d.all;
      expect(all, hasLength(2), reason: d.name);
      expect(all.first.endAt, now, reason: d.name);
    }
  });

  test('zabudnutý časovač iného zariadenia sa ukáže po zastavení', () async {
    await a.timer.start(issueA);
    await a.sync.sync();
    now = now.add(const Duration(minutes: 20));
    await b.timer.start(issueB);
    await b.sync.sync();
    expect(b.timer.running?.issueId, issueB.id);
    now = now.add(const Duration(minutes: 20));
    await b.timer.stop();
    await b.sync.sync();
    expect(b.timer.running?.issueId, issueA.id);
    expect(b.timer.running?.device, 'A');
  });

  test('nečinnosť sleduje zariadenie, na ktorom sa pracuje', () async {
    await a.timer.start(issueA);
    await both();
    expect(b.timer.running?.device, 'A');
    now = now.add(const Duration(minutes: 5));
    await b.timer.tick();
    await b.sync.takeOver();
    expect(b.timer.running?.device, isNull);
    await a.sync.sync();
    expect(a.timer.running?.device, 'B');

    // Na A sa už nepracuje, časovač však beží ďalej.
    a.lastInput = now;
    for (var i = 0; i < 6; i++) {
      now = now.add(const Duration(minutes: 5));
      await a.timer.tick();
      await b.timer.tick();
    }
    expect(a.timer.running, isNotNull);

    // Zastaví ho až nečinnosť na B.
    b.lastInput = now;
    now = now.add(const Duration(minutes: 30));
    await b.timer.tick();
    expect(b.timer.running, isNull);
    expect(b.timer.idle?.since, b.lastInput);
    await both();
    expect(a.timer.running, isNull);
    expect((await a.only).endAt, b.lastInput);
  });

  test('uspaný počítač po zobudení nezastaví časovač inde', () async {
    // Skutočný čas, lebo čas zmeny v databáze je tiež skutočný.
    // Časovač beží od predvčera, zastavenie ho teda rozdelí na časti.
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day - 2, 22);
    await a.timer.start(issueA);
    await a.entries.add(
      issue: issueA,
      start: now.subtract(const Duration(hours: 2)),
      end: now.subtract(const Duration(hours: 1)),
    );
    await both();
    a.lastInput = now.add(const Duration(hours: 5));
    await b.sync.takeOver();

    // A sa zobudí a bez spojenia ešte nevie, že sa pracuje na B.
    now = now.add(const Duration(hours: 9));
    a.timer.awayCountsAsIdle = false; // rozhoduje len lastInput
    await a.timer.tick();
    expect(a.timer.idle, isNotNull);
    expect(await a.all, hasLength(3));
    await both(3);
    for (final d in [a, b]) {
      expect(d.timer.running?.issueId, issueA.id, reason: d.name);
      expect(await d.all, hasLength(2), reason: d.name);
    }
    expect(a.timer.idle, isNull);
  });

  test('pred zastavením pre nečinnosť sa overí stav inde', () async {
    await a.timer.start(issueA);
    await both();
    a.timer.beforeIdle = a.sync.sync;
    a.lastInput = now;
    await b.sync.takeOver();
    now = now.add(const Duration(minutes: 30));
    await a.timer.tick();
    expect(a.timer.running, isNotNull);
    await a.sync.sync();
    await a.timer.tick();
    expect(a.timer.running?.device, 'B');
    expect(a.timer.idle, isNull);

    // Keď na B nikto nie je, zastaví sa pri poslednej aktivite.
    await a.sync.takeOver();
    final last = a.lastInput = now;
    await a.timer.tick();
    now = now.add(const Duration(minutes: 30));
    await a.timer.tick();
    await a.sync.sync();
    await pumpEventQueue();
    a.lastInput = null;
    await a.timer.tick();
    expect(a.timer.running, isNull);
    expect(a.timer.idle?.since, last);
  });

  test('neaktuálne zariadenie zastavený časovač neoživí', () async {
    await a.timer.start(issueA);
    await both();
    now = now.add(const Duration(minutes: 5));
    await a.timer.stop();
    await a.sync.sync();
    await b.sync.takeOver();
    expect(b.timer.running, isNull);
    await both();
    expect((await a.only).endAt, now);
  });

  test('zmenu z iného zariadenia oznámi databáza hneď', () async {
    await both();
    final events = StreamIterator(b.sync.remoteChanges);
    addTearDown(events.cancel);
    expect(await events.moveNext(), isTrue); // po pripojení
    await a.timer.start(issueA);
    await a.sync.sync();
    expect(await events.moveNext().timeout(const Duration(seconds: 5)), isTrue);
    await b.sync.sync();
    expect(b.timer.running?.issueId, issueA.id);

    // Vlastný zápis späť nepríde, najbližšia udalosť je až zmena z A.
    await b.timer.stop();
    await b.sync.sync();
    await a.sync.sync();
    final next = events.moveNext();
    var came = false;
    unawaited(next.then((_) => came = true));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(came, isFalse);
    await a.db.setPref('idleMinutes', '25');
    await a.sync.sync();
    expect(await next.timeout(const Duration(seconds: 5)), isTrue);
  });

  group('nastavenia', () {
    Future<List<Absence>> absences(Device d) =>
        d.db.select(d.db.absences).get();
    Future<AbsenceType> type(Device d, String name) => (d.db.select(
      d.db.absenceTypes,
    )..where((t) => t.name.equals(name))).getSingle();
    Future<void> absence(Device d, int day, {int type = 1}) => d.db
        .into(d.db.absences)
        .insert(
          AbsencesCompanion.insert(
            typeId: type,
            day: DateTime.utc(2026, 12, day),
          ),
        );

    test('prenesie sa všetko, čo nepatrí jednému počítaču', () async {
      await a.db.rememberIssue(issueA);
      await (a.db.update(a.db.issues))
          .write(const IssuesCompanion(favorite: Value(true)));
      await (a.db.update(a.db.absenceTypes)..where((t) => t.id.equals(1)))
          .write(AbsenceTypesCompanion(issueId: Value(issueA.id)));
      await a.db
          .into(a.db.absenceTypes)
          .insert(
            AbsenceTypesCompanion.insert(
              name: 'Školenie',
              effect: AbsenceEffect.worked,
            ),
          );
      final own = await type(a, 'Školenie');
      await absence(a, 21, type: own.id);
      await a.db
          .into(a.db.fundVersions)
          .insert(
            FundVersionsCompanion.insert(
              validFrom: DateTime.utc(2026, 12),
              mon: 450,
              tue: 450,
              wed: 450,
              thu: 450,
              fri: 360,
              sat: 0,
              sun: 0,
            ),
          );
      await a.db
          .into(a.db.customHolidays)
          .insert(
            CustomHolidaysCompanion.insert(
              day: DateTime.utc(2026, 12, 31),
              name: 'Firemné voľno',
            ),
          );
      await a.db.setPref('idleMinutes', '25');
      await a.db.setPref('hotkey', 'Ctrl+Alt+X');
      await a.db.setPref('url', 'https://redmine.example.com');
      // Iné ID typov na B, aby sa neprenášali lokálne čísla.
      await b.db
          .into(b.db.absenceTypes)
          .insert(
            AbsenceTypesCompanion.insert(
              name: 'Iný',
              effect: AbsenceEffect.worked,
            ),
          );
      var told = 0;
      b.sync.onSettings = () async => told++;
      await both();

      expect(told, 1);
      expect(await b.db.pref('idleMinutes'), '25');
      expect(await b.db.pref('hotkey'), isNull);
      expect(await b.db.pref('url'), isNull);
      expect((await type(b, 'Dovolenka')).issueId, issueA.id);
      final issue = await b.db.select(b.db.issues).getSingle();
      expect((issue.subject, issue.favorite), (issueA.subject, true));
      expect((await absences(b)).single.typeId, (await type(b, 'Školenie')).id);
      expect((await b.db.select(b.db.fundVersions).get()).last.fri, 360);
      expect(await b.db.select(b.db.customHolidays).get(), hasLength(1));
      expect(await a.db.select(a.db.absenceTypes).get(), hasLength(8));

      // Iný názov úlohy na jednom zariadení nerozbehne prepisovanie.
      await b.db.rememberIssue(IssueRef(issueA.id, 'Premenovaná', 'P'));
      expect(await b.sync.hasChanges, isFalse);
      expect(await a.sync.hasChanges, isFalse);
    });

    test('zmena aj zmazanie po prvej synchronizácii', () async {
      await absence(a, 21);
      await absence(a, 22);
      await both();
      expect(await absences(b), hasLength(2));
      await b.db.delete(b.db.absences).delete((await absences(b)).first);
      await a.db.setPref('theme', 'dark');
      await both();
      expect(await absences(a), hasLength(1));
      expect(await b.db.pref('theme'), 'dark');
      await a.db.setPref('theme', 'light');
      await both();
      expect(await b.db.pref('theme'), 'light');

      // Zmazaný a znova pridaný deň voľna ostane.
      Future<void> holiday(String name) => a.db
          .into(a.db.customHolidays)
          .insert(
            CustomHolidaysCompanion.insert(
              day: DateTime.utc(2026, 12, 31),
              name: name,
            ),
          );
      await holiday('x');
      await both();
      await a.db.delete(a.db.customHolidays).go();
      await both();
      expect(await b.db.select(b.db.customHolidays).get(), isEmpty);
      await holiday('y');
      await both();
      expect((await b.db.select(b.db.customHolidays).getSingle()).name, 'y');
    });

    test('pripojenie druhého počítača nič nezdvojí ani neprepíše', () async {
      await absence(a, 21);
      await a.db.setPref('idleMinutes', '25');
      await a.sync.sync();
      await absence(b, 21);
      await absence(b, 22);
      await b.db.setPref('idleMinutes', '7');
      await both();
      for (final d in [a, b]) {
        expect(await absences(d), hasLength(2), reason: d.name);
        expect(await d.db.pref('idleMinutes'), '25', reason: d.name);
      }
    });

    test('súbežná úprava: platí neskôr odoslaná, zmazanie prehrá', () async {
      await absence(a, 21);
      await both();
      await a.db.setPref('idleMinutes', '20');
      await b.db.setPref('idleMinutes', '30');
      await a.db.delete(a.db.absences).go();
      await b.db
          .update(b.db.absences)
          .write(const AbsencesCompanion(note: Value('presun')));
      await both();
      for (final d in [a, b]) {
        expect(await d.db.pref('idleMinutes'), '30', reason: d.name);
        expect((await absences(d)).single.note, 'presun', reason: d.name);
      }
    });

    test('hodnota, ktorej appka nerozumie, nič nepokazí', () async {
      await both();
      final uid = a.client.uid;
      for (final (key, value) in [
        ('pref-idleMinutes', {'value': 'veľa'}),
        ('pref-novinka', {'value': 1}),
        (
          'absence-x',
          {
            'value': {'type': 'neznámy', 'day': '2026-12-21'},
          },
        ),
        ('fund-nie', {'value': '1 2'}),
        ('type-1', {'value': 5}),
        ('zle', 3),
      ]) {
        await a.client.patch('users/$uid/settings', {key: value});
      }
      await a.client.patch('users/$uid/signal', {
        'settings': {'.sv': 'timestamp'},
      });
      await b.sync.sync();
      expect(await b.db.pref('idleMinutes'), isNull);
      expect(await b.sync.hasChanges, isFalse);
      expect((await type(b, 'Dovolenka')).id, 1);
    });
  });

  test('cudzí používateľ záznamy nevidí', () async {
    await add(a);
    await a.sync.sync();
    final other = 'x$email';
    await firebase.addUser(other, 'tajne-heslo');
    final c = Device('C', firebase, redmine, () => now);
    addTearDown(c.db.close);
    await c.login(other);
    await c.sync.sync();
    expect(await c.all, isEmpty);
    await expectLater(
      c.client.get('users/${a.client.uid}/entries'),
      throwsA(isA<FirebaseException>()),
    );
    await expectLater(
      c.client.patch('company', {'config': 1}),
      throwsA(isA<FirebaseException>()),
    );
    await expectLater(
      c.client.patch('admins', {c.client.uid!: true}),
      throwsA(isA<FirebaseException>()),
    );
  });

  test('obnovené prihlásenie bez hesla', () async {
    final c = FirebaseClient(
      databaseUrl: firebase.url,
      apiKey: 'test',
      hosts: firebase.hosts,
      httpClient: firebase.client(),
    )..refreshToken = a.client.refreshToken;
    await expectLater(c.get('users/${a.client.uid}/entries'), completes);
    expect(c.uid, a.client.uid);
  });

  test(
    'zlé heslo',
    () => expectLater(
      a.client.signIn(email, 'ine-heslo'),
      throwsA(
        isA<FirebaseException>().having(
          (e) => e.message,
          'message',
          contains('nesedí'),
        ),
      ),
    ),
  );

  test('iný používateľ alebo databáza začne odznova', () async {
    await add(a);
    await a.sync.sync();
    final other = 'y$email';
    await firebase.addUser(other, 'tajne-heslo');
    await a.client.signIn(other, 'tajne-heslo');
    await a.sync.check();
    await a.sync.sync();
    final c = Device('C', firebase, redmine, () => now);
    addTearDown(c.db.close);
    await c.login(other);
    await c.sync.sync();
    expect(await c.all, hasLength(1));
  });

  group('len napodobnený Firebase', () {
    FakeFirebase fake() => firebase as FakeFirebase;

    test('bez Firebase sa dá trackovať aj odoslať', () async {
      final id = await add(a);
      await a.sync.sync();
      fake().offline = true;
      await expectLater(a.sync.sync(), throwsA(isA<FirebaseException>()));
      expect((await a.submitter.submit(a.redmine, [id])).sent, 1);
      fake().offline = false;
      await both();
      expect((await b.only).status, EntryStatus.sent);
    });

    test('zmena počas zápisu sa nestratí', () async {
      await add(a);
      await a.sync.sync();
      await edit(a, 'prvá');
      var once = true;
      fake().before = (r) async {
        if (r.method != 'PUT' || !once) return;
        once = false;
        await edit(a, 'druhá');
      };
      await a.sync.sync();
      expect(await a.sync.hasChanges, isTrue);
      await both();
      expect((await b.only).comment, 'druhá');
    });

    test('databáza otvorená každému sa odmietne', () async {
      fake().open = true;
      await expectLater(
        a.sync.check(),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.message,
            'message',
            contains('ktokoľvek'),
          ),
        ),
      );
    });

    test('chýbajúce pravidlá', () async {
      fake().indexed = false;
      await expectLater(
        a.sync.check(),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.message,
            'message',
            contains('pravidlá z návodu'),
          ),
        ),
      );
    });

    test('nezrozumiteľný uzol sa preskočí', () async {
      fake().data[a.client.uid!] = {
        'x': {'at': 5, 'status': 'nič'},
      };
      await a.sync.sync();
      expect(await a.all, isEmpty);
    });
  }, skip: TestFirebase() is! FakeFirebase);

  test('token sa posiela len na adresy Firebase', () {
    for (final bad in [
      'http://test.firebaseio.com',
      'https://example.com',
      'https://firebaseio.com.example.com',
      'test',
      '',
    ]) {
      expect(
        () => FirebaseClient.parseDatabaseUrl(bad),
        throwsA(isA<FirebaseException>()),
        reason: bad,
      );
    }
    expect(
      '${FirebaseClient.parseDatabaseUrl(' https://a-default-rtdb.europe-west1.firebasedatabase.app/ ')}',
      'https://a-default-rtdb.europe-west1.firebasedatabase.app',
    );
  });
}
