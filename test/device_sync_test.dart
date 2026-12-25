import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/firebase/firebase_client.dart';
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
    timer = TimerService(db, now: clock, lastInput: clock);
    entries = EntryService(db, now: clock);
    sync = DeviceSync(db, timer, client, deviceId: name, deviceName: name);
    submitter = SubmitService(
      db,
      SyncService(db, now: clock),
      now: clock,
      verifyDelays: const [Duration.zero],
    )..claim = sync.claim;
  }
  final String name;
  final DateTime Function() clock;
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
