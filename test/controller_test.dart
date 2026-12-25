import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/format.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/firebase/firebase_client.dart';
import 'package:redmine_tracker/services/app_controller.dart';
import 'package:redmine_tracker/services/entry_service.dart';

import 'fake_firebase.dart';
import 'helpers.dart';

void main() {
  late AppDatabase db;
  late FakeRedmine redmine;
  late FakeFirebase firebase;
  late FakeDesktop desktop;
  late AppController app;
  late DateTime now;
  final day = DateTime.utc(2026, 12, 16);

  setUp(() async {
    now = DateTime(2026, 12, 16, 15);
    db = memoryDb();
    redmine = FakeRedmine();
    firebase = FakeFirebase();
    await firebase.addUser('ja@example.com', 'heslo');
    desktop = FakeDesktop();
    app = AppController(
      db: db,
      desktop: desktop,
      now: () => now,
      httpClient: redmine.client,
      firebaseHttp: firebase.client,
      verifyDelays: const [Duration.zero],
    );
    await app.init(timers: false);
  });
  tearDown(() async {
    await pumpEventQueue(times: 100);
    app.dispose();
    await pumpEventQueue();
    await db.close();
  });

  Future<int> add(int from, int minutes, [IssueRef issue = issueA]) =>
      app.entries.add(
        issue: issue,
        start: DateTime(2026, 12, 16, from),
        end: DateTime(2026, 12, 16, from, minutes),
        activityId: 9,
      );
  Future<void> connect() async {
    await app.connect('redmine.example.com', 'test-key');
    await pumpEventQueue(times: 200);
  }

  test('súčet dňa: draft, odoslané aj z Redmine, každé raz', () async {
    redmine.addTime(issue: 102, day: '2026-12-16', hours: 0.42);
    await connect();
    final sent = await add(8, 60);
    await add(10, 30);
    expect((await app.submit([sent])).ok, isTrue);
    await app.refresh();
    await app.reload();
    expect(app.rowsFor(day).map((r) => r.state), [
      RowState.sent,
      RowState.draft,
      RowState.external,
    ]);
    expect(app.workedOn(day), 60 + 30 + 25);
    await app.saveSettings((s) => s.countDrafts = false);
    expect(app.workedOn(day), 60 + 25);
  });

  test('záznam z doterajšieho trackera má čas a čistý komentár', () async {
    redmine
      ..addTime(issue: 101, day: '2026-12-16', hours: .5)
      ..addTime(
        issue: 102,
        day: '2026-12-16',
        hours: 1,
        comment: 'rmapp:Ukážka;12:30:00-13:30:00',
      )
      ..addTime(
        issue: 101,
        day: '2026-12-16',
        hours: 2,
        comment: 'rmapp:Ráno;08:00:00-10:00:00',
      );
    await connect();
    await app.refresh();
    await app.reload();
    final rows = app.rowsFor(day);
    expect(rows.map((r) => r.comment), ['Ráno', 'Ukážka', '']);
    expect(rows.map((r) => r.tracked?.from), [480, 750, null]);
    expect(AppController.untimed(rows), 30);
    await app.startIssue(issueB, like: rows[1]);
    expect(app.timer.running!.comment, 'Ukážka');
  });

  test('neprítomnosť zapísaná do úlohy', () async {
    final base = app.dayBalance(day);
    AbsenceType type(String name) =>
        app.absenceTypes.firstWhere((t) => t.name.startsWith(name));
    for (final name in ['Dovolenka', 'Náhradné']) {
      await app.setAbsenceIssue(type(name), issueB);
    }
    await app.reload();
    // Od stredy do budúceho pondelka, víkend sa preskočí.
    await app.logAbsence(
      type: type('Dovolenka'),
      first: day,
      last: addDays(day, 5),
      note: 'hory',
    );
    final all = await db.select(db.timeEntries).get();
    expect(all, hasLength(4));
    expect(all.every((e) => e.issueId == 102 && !e.running), isTrue);
    expect(all.first.comment, 'Dovolenka: hory');
    expect(all.first.status, EntryStatus.draft);
    // Neráta sa dvakrát a nie je to odpracovaný čas.
    final b = app.dayBalance(day);
    expect((b.worked, b.credited, b.balance), (0, base.baseFund, 0));
    // Tá istá úloha, iný typ: náhradné voľno zostatok uberie.
    final next = addDays(day, 1);
    await app.entries.delete([
      for (final e in all)
        if (e.day == next) e.id,
    ]);
    await app.logAbsence(type: type('Náhradné'), first: next, last: next);
    expect(app.dayBalance(next).balance, -base.baseFund);
    // Hneď po dovolenke sa časovač nesmie ponúknuť na jej úlohe.
    expect(app.recent().map((i) => i.id), isNot(contains(102)));
    await expectLater(
      app.logAbsence(
        type: type('Dovolenka'),
        first: DateTime.utc(2026, 12, 19),
        last: DateTime.utc(2026, 12, 20),
      ),
      throwsA(isA<UserError>()),
    );
  });

  test('predvolená aktivita', () async {
    redmine.intercept = (r) =>
        r.url.path == '/enumerations/time_entry_activities.json'
        ? FakeRedmine.json({
            'time_entry_activities': [
              {'id': 9, 'name': 'Vývoj', 'active': true},
              {'id': 12, 'name': 'Standard work', 'active': true},
            ],
          })
        : null;
    await add(8, 30, issueB);
    await connect();
    await app.startIssue(issueA);
    expect(app.timer.running!.activityId, 12);
    expect(app.timer.running!.activityName, 'Standard work');
    // Pokračovanie v zázname si nechá jeho aktivitu.
    await app.reload();
    await app.startIssue(issueB, like: app.rowsFor(day).first);
    expect(app.timer.running!.activityId, 9);
    await app.saveSettings((s) => s.activityId = 9);
    await app.startIssue(issueA);
    expect(app.timer.running!.activityId, 9);
  });

  test('adresa úlohy v prehliadači', () async {
    expect(app.issueUrl(101), isNull);
    app.settings.url = 'https://redmine.example.com/podadresar/';
    app.openIssue(101);
    expect(desktop.opened, 'https://redmine.example.com/podadresar/issues/101');
    expect(app.issueUrl(0), isNull);
  });

  test('možná duplicita sa ráta raz, po rozhodnutí podľa voľby', () async {
    redmine.addTime(issue: 101, day: '2026-12-16', hours: 1);
    await connect();
    final id = await add(8, 58);
    await app.reload();
    expect(app.rowsFor(day).first.state, RowState.duplicate);
    expect(app.workedOn(day), 60);
    await app.entries.markSeparate(id, 9000);
    await app.reload();
    expect(app.workedOn(day), 118);
  });

  test('záznam zmazaný v Redmine sa prestane rátať', () async {
    await connect();
    final id = await add(8, 60);
    await app.submit([id]);
    redmine.times.clear();
    now = now.add(const Duration(minutes: 1));
    await app.refresh();
    await app.reload();
    expect(app.rowsFor(day).single.missing, isTrue);
    expect(app.workedOn(day), 0);
  });

  test('bežiaci časovač cez polnoc sa ráta každému dňu jeho časť', () async {
    now = DateTime(2026, 12, 16, 23);
    await app.startIssue(issueA);
    now = DateTime(2026, 12, 17, 1, 30);
    await app.reload();
    expect(app.workedOn(day), 60);
    expect(app.workedOn(addDays(day, 1)), 90);
  });

  test('zmena fondu neprepočíta staršie dni', () async {
    await db
        .into(db.fundVersions)
        .insert(
          FundVersionsCompanion.insert(
            validFrom: day,
            mon: 360,
            tue: 360,
            wed: 360,
            thu: 360,
            fri: 360,
            sat: 0,
            sun: 0,
          ),
        );
    await app.reload();
    expect(app.dayBalance(addDays(day, -1)).fund, 480);
    expect(app.dayBalance(day).fund, 360);
  });

  test('prenos zostatku do ďalšieho mesiaca', () async {
    final dec = DateTime.utc(2026, 12), nov = DateTime.utc(2026, 11);
    final november = app.monthBalance(nov).closed;
    expect(november, isNegative);
    expect(app.monthBalance(dec).carried, 0);
    await app.saveSettings((s) => s.carryFrom = nov);
    expect(app.monthBalance(dec).carried, november);
  });

  test('skratka zastaví a znova spustí poslednú úlohu', () async {
    await app.startIssue(issueA);
    desktop.hotkey!();
    now = now.add(const Duration(minutes: 5));
    await pumpEventQueue();
    expect(app.timer.running, isNull);
    await app.reload();
    desktop.hotkey!();
    await pumpEventQueue();
    expect(app.timer.running!.issueId, issueA.id);
    expect(desktop.tray!.running, isTrue);
  });

  test('API kľúč nie je v databáze ani v nastaveniach', () async {
    await connect();
    expect(desktop.apiKey, 'test-key');
    final prefs = await db.select(db.prefs).get();
    expect(prefs.any((p) => p.value.contains('test-key')), isFalse);
  });

  test('zmeny aj zmazania záznamov sa evidujú pod globálnym ID', () async {
    final a = await add(9, 30), b = await add(11, 45);
    final uids = [(await db.entry(a))!.uid, (await db.entry(b))!.uid];
    expect(uids.toSet().length, 2);
    await app.entries.delete([a]);
    final log = {
      for (final c in await db.select(db.entryChanges).get()) c.uid: c.deleted,
    };
    expect(log, {uids[0]: true, uids[1]: false});
  });

  group('ručné úpravy', () {
    test('rozdelenie zachová súčet', () async {
      final id = await add(9, 95);
      await app.entries.split(
        id,
        DateTime(2026, 12, 16, 9, 50),
        first: (issueA, 'a'),
        second: (issueB, 'b'),
      );
      await app.reload();
      final rows = app.rowsFor(day);
      expect(rows.map((r) => (r.issue.id, r.minutes, r.comment)), [
        (101, 50, 'a'),
        (102, 45, 'b'),
      ]);
    });

    test('zlúčenie sčíta trvania bez prestávky', () async {
      final a = await add(9, 30), b = await add(11, 45);
      await app.entries.merge([a, b]);
      await app.reload();
      expect(app.rowsFor(day).single.minutes, 75);
    });

    test('rôzne úlohy sa zlúčiť nedajú', () async {
      final a = await add(9, 30), b = await add(11, 45, issueB);
      await expectLater(app.entries.merge([a, b]), throwsA(isA<UserError>()));
    });

    test('koniec pred začiatkom sa odmietne', () async {
      await expectLater(add(9, 0), throwsA(isA<UserError>()));
      await expectLater(add(9, -5), throwsA(isA<UserError>()));
    });
  });

  test('obľúbená úloha ostane obľúbená aj po ďalšom použití', () async {
    await app.toggleFavorite(issueA);
    await db.rememberIssue(issueA, usedAt: now);
    await app.reload();
    expect(app.favorites.single, issueA);
    expect(app.recent().single, issueA);
  });

  test('synchronizácia prežije reštart bez hesla a dá sa odhlásiť', () async {
    await add(9, 30);
    await app.connectDevices(
      url: firebase.url,
      key: 'web-kluc',
      email: 'ja@example.com',
      password: 'heslo',
    );
    expect(firebase.data['ja'], hasLength(1));
    final saved = [
      for (final p in await db.select(db.prefs).get()) '${p.key}=${p.value}',
    ].join('\n');
    expect(saved, isNot(contains('heslo')));
    expect(saved, isNot(contains('refresh-')), reason: 'len v úložisku');

    AppController again() => AppController(
      db: db,
      desktop: desktop,
      now: () => now,
      httpClient: redmine.client,
      firebaseHttp: firebase.client,
    );
    var second = again();
    await second.init(timers: false);
    await add(11, 30);
    await second.syncDevices();
    expect(second.devicesError, isNull);
    expect(firebase.data['ja'], hasLength(2));

    firebase.offline = true;
    await second.syncDevices();
    expect(second.devicesError, contains('nie je dostupný'));
    firebase.offline = false;

    await second.disconnectDevices();
    expect(desktop.firebaseToken, isNull);
    expect(await db.select(db.timeEntries).get(), hasLength(2));
    second.dispose();
    second = again();
    await second.init(timers: false);
    expect(second.devices, isNull);
    second.dispose();
  });

  test('zlé údaje synchronizáciu nezapnú', () async {
    for (final (url, key, password) in [
      ('https://example.com', 'k', 'heslo'),
      (firebase.url, 'zly', 'heslo'),
      (firebase.url, 'k', 'zle'),
    ]) {
      await expectLater(
        app.connectDevices(
          url: url,
          key: key,
          email: 'ja@example.com',
          password: password,
        ),
        throwsA(isA<FirebaseException>()),
      );
    }
    expect(app.devices, isNull);
    expect(desktop.firebaseToken, isNull);
  });

  test('spustenie časovača sa na druhom počítači ukáže hneď', () async {
    final firebase = FakeFirebase();
    await firebase.addUser('ja@example.com', 'heslo');
    final apps = <AppController>[];
    final desktops = [FakeDesktop(), FakeDesktop(isBrowser: true)];
    var ahead = Duration.zero;
    for (final (i, desktop) in desktops.indexed) {
      desktop.deviceName = 'PC${i + 1}';
      final app = AppController(
        now: () => DateTime.now().add(ahead),
        db: memoryDb(),
        desktop: desktop,
        firebaseHttp: firebase.client,
      );
      apps.add(app);
      await app.init();
      await app.connectDevices(
        url: firebase.url,
        key: 'k',
        email: 'ja@example.com',
        password: 'heslo',
      );
    }
    addTearDown(() async {
      for (final app in apps) {
        app.dispose();
        await app.db.close();
      }
    });
    final [first, second] = apps;
    Future<void> until(String what, bool Function() ok) async {
      final limit = Stopwatch()..start();
      while (!ok()) {
        expect(
          limit.elapsed,
          lessThan(const Duration(seconds: 3)),
          reason: what,
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    await until('obaja počúvajú', () => firebase.listening == 2);
    await first.startIssue(issueA);
    await until(
      'časovač na druhom',
      () => second.timer.running?.issueId == issueA.id,
    );
    expect(desktops[1].tray?.running, isTrue);
    expect(second.timer.running?.device, 'PC1');

    // Kto pracuje na druhom počítači, ten časovač aj stráži.
    second.usedInBrowser();
    ahead = const Duration(minutes: 2);
    second.usedInBrowser();
    await until(
      'prevzatie časovača',
      () => first.timer.running?.device == 'PC2',
    );
    expect(second.timer.running?.device, isNull);
    await second.timer.stop();
    await until('stop na prvom', () => first.timer.running == null);
    await first.saveSettings(
      (s) => s
        ..theme = AppTheme.dark
        ..idleMinutes = 25,
    );
    await until(
      'nastavenia na druhom',
      () => second.settings.theme == AppTheme.dark,
    );
    expect(second.timer.idleLimit, const Duration(minutes: 25));

    // Po výpadku sa počúvanie obnoví samo.
    firebase.dropStreams();
    await until('výpadok', () => firebase.listening == 0);
    await until('obnovené', () => firebase.listening == 2);
    await second.startIssue(issueB);
    await until(
      'časovač po výpadku',
      () => first.timer.running?.issueId == issueB.id,
    );

    await second.disconnectDevices();
    await first.timer.stop();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(second.timer.running?.issueId, issueB.id);
  });
}
