import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/redmine/redmine_client.dart';
import 'package:redmine_tracker/server/server_client.dart';
import 'package:redmine_tracker/server/workspaces.dart';
import 'package:redmine_tracker/services/entry_service.dart';

import 'fake_server.dart';
import 'helpers.dart';

/// Jedno zariadenie. Databázy prežijú reštart appky.
class Machine {
  Machine(this.fake, this.redmine, String name)
    : desktop = FakeDesktop()..deviceName = name;
  final FakeServer fake;
  final FakeRedmine redmine;
  final FakeDesktop desktop;
  final home = memoryDb();
  final databases = <String, AppDatabase>{};
  late Workspaces w;

  Future<Workspaces> start({bool timers = false}) async {
    w = Workspaces(
      home: home,
      desktop: desktop,
      openDatabase: (name) async => databases[name] ??= memoryDb(),
      serverHttp: fake.client,
      httpClient: redmine.client,
      poll: const Duration(milliseconds: 5),
    );
    await w.init(timers: timers);
    return w;
  }

  Future<void> signIn() async {
    fake.approved = true;
    await w.signIn('tracker.example.com');
  }

  Future<int> add(String comment) => w.app.entries.add(
    issue: issueA,
    start: DateTime(2026, 12, 16, 9),
    end: DateTime(2026, 12, 16, 10),
    activityId: 9,
    activityName: 'Vývoj',
    comment: comment,
  );

  Future<List<String>> get comments async => [
    for (final e in await w.app.db.select(w.app.db.timeEntries).get())
      e.comment,
  ];
}

void main() {
  late FakeRedmine redmine;
  late FakeServer fake;
  late Machine a, b;

  setUp(() async {
    redmine = FakeRedmine();
    fake = FakeServer(redmine);
    a = Machine(fake, redmine, 'A');
    b = Machine(fake, redmine, 'B');
    await a.start();
  });
  tearDown(() async {
    a.w.dispose();
    await fake.close();
    await pumpEventQueue();
    for (final m in [a, b]) {
      await m.home.close();
      for (final db in m.databases.values) {
        await db.close();
      }
    }
  });

  test('prihlásenie čaká na potvrdenie v prehliadači', () async {
    expect(a.w.companyId, isNull);
    final signedIn = a.w.signIn('tracker.example.com');
    while (fake.polls < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(a.w.connecting!.code, 'ABCD-EFGH-JKLM');
    expect(a.desktop.opened, '${FakeServer.base}pripojit/ABCD-EFGH-JKLM');
    expect(a.w.account, isNull);
    fake.approved = true;
    await signedIn;
    expect(a.w.account!.email, 'jana@example.com');
    expect(a.w.companyId, 1);
    expect(a.desktop.serverToken, 'token-0');
    expect(a.w.app.connected, isFalse, reason: 'chýba kľúč Redmine');
  });

  test('zrušené prihlásenie nič nezmení', () async {
    final signedIn = a.w.signIn('tracker.example.com');
    while (fake.polls < 1) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    a.w.cancelSignIn();
    fake.approved = true;
    await signedIn;
    expect(a.w.account, isNull);
    expect(a.desktop.serverToken, isNull);
  });

  test('po reštarte je appka v tej istej firme, aj bez spojenia', () async {
    await a.signIn();
    await a.w.open(2);
    a.w.dispose();
    fake.down = true;
    await a.start();
    expect(a.w.companyId, 2);
    await a.add('offline');
    await a.w.app.syncDevices();
    expect(a.w.app.devicesError, contains('nie je dostupný'));
    fake.down = false;
    await a.w.app.syncDevices();
    expect(fake.entries[2]!.values.single['comment'], 'offline');
  });

  test('záznamy firiem a súkromné sa nemiešajú', () async {
    await a.add('súkromný');
    await a.signIn();
    await a.add('prvá');
    await a.w.open(2);
    expect(await a.comments, isEmpty);
    await a.add('druhá');
    await a.w.app.syncDevices();
    await a.w.open(1);
    expect(await a.comments, ['prvá']);
    await a.w.open(null);
    expect(await a.comments, ['súkromný']);
    expect(fake.entries[1]!.values.single['comment'], 'prvá');
    expect(fake.entries[2]!.values.single['comment'], 'druhá');
  });

  test('druhé zariadenie má čas, časovač aj nastavenia hneď', () async {
    a.w.dispose();
    await a.start(timers: true);
    await a.signIn();
    await b.start(timers: true);
    await b.signIn();
    Future<void> until(FutureOr<bool> Function() done) async {
      for (var i = 0; i < 200 && !await done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(await done(), isTrue);
    }

    await a.add('spoločný');
    await until(() async => (await b.comments).contains('spoločný'));
    await a.w.app.startIssue(issueB);
    await until(() => b.w.app.timer.running?.issueId == issueB.id);
    expect(b.w.app.timer.running!.device, 'A');
    await b.w.app.saveSettings((s) => s.idleMinutes = 25);
    await until(() => a.w.app.settings.idleMinutes == 25);
    b.w.dispose();
  });

  test('po odchode z firmy neostane otvorené spojenie s oznamami', () async {
    a.w.dispose();
    await a.start(timers: true);
    await a.signIn();
    await pumpEventQueue(times: 50);
    expect(fake.listening, 1);
    await a.w.open(2);
    await pumpEventQueue(times: 50);
    expect(fake.listening, 1);
    await a.w.open(null);
    await pumpEventQueue(times: 50);
    expect(fake.listening, 0);
  });

  test('Redmine ide cez server s kľúčom, ktorý v appke nie je', () async {
    await a.signIn();
    await expectLater(
      a.w.app.connectCompany('zly'),
      throwsA(
        isA<UserError>().having((e) => e.message, 'text', contains('platný')),
      ),
    );
    await a.w.app.connectCompany('dobry');
    expect(a.w.app.me!.name, 'Test Tester');
    expect(a.desktop.apiKey, isNull);
    expect(a.w.app.issueUrl(101), 'https://redmine.example.com/issues/101');

    final id = await a.add('práca');
    final result = await a.w.app.submit([id]);
    expect(result.sent, 1);
    expect(redmine.times.single['comments'], 'práca');
    expect(redmine.requests, isEmpty, reason: 'priamo sa nevolal');

    // Kľúč zadaný inde platí aj tu.
    await b.start();
    await b.signIn();
    expect(b.w.app.connected, isTrue);
    b.w.dispose();
  });

  test('chyba servera sa nepomýli s chybou Redmine', () async {
    await a.signIn();
    await a.w.app.connectCompany('dobry');
    await pumpEventQueue();
    fake.companies.first['redmineKey'] = false;
    await expectLater(
      a.w.app.client!.currentUser(),
      throwsA(
        isA<RedmineException>()
            .having((e) => e.kind, 'druh', RedmineErrorKind.rejected)
            .having((e) => e.message, 'text', contains('Zadajte svoj API')),
      ),
    );
    await a.w.refresh();
    expect(a.w.app.connected, isFalse);
  });

  test('nová adresa Redmine zahodí kópiu záznamov z predošlého', () async {
    await a.signIn();
    redmine.addTime(issue: 101, day: '2026-12-16', hours: 1);
    await a.w.app.connectCompany('dobry');
    await a.w.app.refresh(DateTime.utc(2026, 12));
    final db = a.w.app.db;
    await pumpEventQueue(times: 200);
    expect(await db.select(db.remoteEntries).get(), isNotEmpty);
    fake.companies.first
      ..['redmineUrl'] = 'https://novy.example.com'
      ..['redmineKey'] = false;
    await a.w.refresh();
    expect(await db.select(db.remoteEntries).get(), isEmpty);
    expect(a.w.app.settings.url, 'https://novy.example.com');
  });

  test('kto príde o prístup, vráti sa do súkromného použitia', () async {
    await a.signIn();
    fake.companies.first['active'] = false;
    await a.w.app.syncDevices();
    await pumpEventQueue(times: 200);
    expect(a.w.companyId, isNull);
    expect(a.w.app.notice.value, contains('Prvá'));
    await expectLater(a.w.open(1), throwsA(isA<UserError>()));
  });

  test('po zrušení prihlásenia čas ostane a po novom sa pošle', () async {
    await a.signIn();
    fake.tokens.clear();
    await a.add('neposlaný');
    await a.w.app.syncDevices();
    await pumpEventQueue(times: 50);
    expect(a.w.signedOut, isTrue);
    expect(a.w.companyId, 1);
    await a.signIn();
    expect(a.w.signedOut, isFalse);
    expect(a.w.companyId, 1);
    await a.w.app.syncDevices();
    expect(fake.entries[1]!.values.single['comment'], 'neposlaný');
  });

  test('odhlásenie zmaže údaje firiem, len ak sú na serveri', () async {
    await a.signIn();
    final id = await a.add('práca');
    await a.w.app.connectCompany('dobry');
    await a.w.app.submit([id]);
    await a.add('ďalšia');
    fake.down = true;
    await expectLater(a.w.signOut(), throwsA(isA<UserError>()));
    expect((await a.comments).length, 2);
    fake.down = false;
    final db = a.w.app.db;
    await a.w.signOut();
    expect(await db.select(db.timeEntries).get(), isEmpty);
    expect(await db.pref('sync.account'), isNull);
    expect(await db.select(db.absenceTypes).get(), hasLength(6));
    expect(a.w.companyId, isNull);
    expect(a.desktop.serverToken, isNull);
    expect(fake.tokens, isEmpty);
    // Po novom prihlásení sa všetko vráti.
    await a.signIn();
    await a.w.app.syncDevices();
    expect(await a.comments, unorderedEquals(['práca', 'ďalšia']));
  });

  test('pripojenie k ďalšej firme kľúčom čaká na správcu', () async {
    await a.signIn();
    await expectLater(a.w.join('zle'), throwsA(isA<ServerException>()));
    await a.w.join('ABCD-ABCD-ABCD');
    expect(a.w.companies.last.pending, isTrue);
    expect(a.w.active.map((c) => c.name), ['Prvá', 'Druhá']);
  });

  test('web na serveri nemá súkromné použitie a používa cookie', () async {
    fake.tokens.add('cookie');
    a.desktop
      ..server = Uri.parse(FakeServer.base)
      ..sessionHeaders = {'Authorization': 'Bearer cookie'};
    a.w.dispose();
    await a.start();
    expect(a.w.companyId, 1);
    await expectLater(a.w.open(null), throwsA(isA<UserError>()));
    await a.add('z webu');
    await a.w.signOut();
    expect(a.desktop.left, '/');
    expect(fake.entries[1]!.values.single['comment'], 'z webu');
    expect(await a.comments, isEmpty);
  });

  test('skratka a lišta ostávajú spoločné pre zariadenie', () async {
    await a.w.app.saveSettings((s) => s.hotkey = 'Ctrl+Alt+R');
    await a.signIn();
    expect(a.w.app.settings.hotkey, 'Ctrl+Alt+R');
    await a.w.app.saveSettings((s) => s.closeToTray = false);
    await a.w.open(null);
    expect(a.w.app.settings.closeToTray, isFalse);
  });
}
