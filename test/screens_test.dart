import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/services/app_controller.dart';
import 'package:redmine_tracker/ui/app.dart';

import 'fake_firebase.dart';
import 'helpers.dart';

/// S `SCREENSHOTS=<priečinok>` uloží aj snímky obrazoviek s vymyslenými dátami.
final shots = Platform.environment['SCREENSHOTS'];

Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        File(f).readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    }
    await loader.load();
  }

  const dir = 'assets/fonts';
  await load('Red Hat Text', [
    for (final w in ['400Regular', '600SemiBold', '700Bold'])
      '$dir/RedHatText_$w.ttf',
  ]);
  await load('Red Hat Display', ['$dir/RedHatDisplay_700Bold.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (root != null && icons.existsSync()) {
    await load('MaterialIcons', [icons.path]);
  }
}

void main() {
  late AppDatabase db;
  late FakeRedmine redmine;
  late FakeFirebase firebase;
  late AppController app;
  final now = DateTime(2026, 12, 16, 14, 42);
  const other = IssueRef(103, 'Vzorová úloha s dlhším názvom na kontrolu', '');

  setUpAll(loadFonts);

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      db = memoryDb();
      redmine = FakeRedmine();
      firebase = FakeFirebase();
      await firebase.addUser('ja@example.com', 'heslo');
      redmine.issues.add({
        ...redmine.issues.first,
        'id': 103,
        'subject': other.subject,
      });
      for (var d = 1; d <= 15; d++) {
        if (d % 7 == 5 || d % 7 == 6 || d == 11) continue;
        redmine.addTime(
          issue: 101 + d % 3,
          day: '2026-12-${'$d'.padLeft(2, '0')}',
          hours: 7.5 + d % 4 / 4,
        );
      }
      redmine
        ..addTime(issue: 101, day: '2026-12-16', hours: .42, comment: 'priamo')
        ..addTime(issue: 102, day: '2026-12-16', hours: .33);
      app = AppController(
        db: db,
        desktop: FakeDesktop(),
        now: () => now,
        httpClient: redmine.client,
        firebaseHttp: firebase.client,
        verifyDelays: const [Duration.zero],
      );
      await app.init(timers: false);
      await app.connect('redmine.example.com', 'test-key');
      await pumpEventQueue(times: 300);
      Future<int> add(IssueRef i, int h, int m, int len, String c) =>
          app.entries.add(
            issue: i,
            start: DateTime(2026, 12, 16, h, m),
            end: DateTime(2026, 12, 16, h, m + len),
            activityId: 9,
            activityName: 'Vývoj',
            comment: c,
          );
      final sent = await add(issueA, 7, 52, 78, 'Hotová časť');
      await app.submit([sent]);
      await add(other, 9, 55, 95, 'Rozpracované');
      await add(issueB, 12, 10, 55, '');
      await add(issueB, 13, 5, 19, 'Podobný ručnému zápisu');
      await app.saveAbsence(
        typeId: 1,
        first: DateTime.utc(2026, 12, 21),
        last: DateTime.utc(2026, 12, 27),
      );
      await app.saveAbsence(
        typeId: 1,
        first: DateTime.utc(2026, 12, 11),
        last: DateTime.utc(2026, 12, 11),
      );
      await db
          .into(db.timeEntries)
          .insert(
            TimeEntriesCompanion.insert(
              issueId: 101,
              startAt: DateTime(2026, 12, 16, 13, 24),
            ),
          );
      await db.setPref('timer.heartbeat', '${now.millisecondsSinceEpoch}');
      await app.timer.restore();
      await app.toggleFavorite(issueA);
      await app.reload();
    });
    await tester.pumpWidget(RedmineTrackerApp(app: app));
    await settle(tester);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (shots == null) return;
    await expectLater(
      find.byType(RedmineTrackerApp),
      matchesGoldenFile('$shots/$name.png'),
    );
  }

  Future<void> go(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).first);
    await settle(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await pumpEventQueue(times: 100);
      app.dispose();
      await db.close();
    });
  }

  testWidgets('úlohy, deň, týždeň, mesiac a nastavenia', (tester) async {
    await start(tester);
    expect(find.text('Nová úloha'), findsOneWidget);
    await shot(tester, 'ulohy');
    await go(tester, 'Dnes / Týždeň / Mesiac');
    expect(find.text('Streda 16. decembra'), findsOneWidget);
    expect(find.text('Možná duplicita'), findsOneWidget);
    expect(find.text('V Redmine, už sa nedá upraviť'), findsOneWidget);
    await shot(tester, 'den');
    await go(tester, 'Týždeň');
    await shot(tester, 'tyzden');
    await go(tester, 'Mesiac');
    expect(find.text('December 2026'), findsOneWidget);
    await shot(tester, 'mesiac');
    await go(tester, 'Nastavenia');
    await shot(tester, 'nastavenia');
    await go(tester, 'Pracovný fond');
    await shot(tester, 'fond');
    await go(tester, 'Synchronizácia');
    expect(find.text('Ako si pripraviť databázu'), findsOneWidget);
    await shot(tester, 'synchronizacia');
    await tester.enterText(find.byType(TextField).at(0), firebase.url);
    await tester.enterText(find.byType(TextField).at(1), 'web-kluc');
    await tester.enterText(find.byType(TextField).at(2), 'ja@example.com');
    await tester.enterText(find.byType(TextField).at(3), 'zle');
    await go(tester, 'Prihlásiť a zapnúť');
    expect(find.textContaining('heslo nesedí'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(3), 'heslo');
    await go(tester, 'Prihlásiť a zapnúť');
    expect(find.text('ja@example.com'), findsOneWidget);
    expect(app.devices, isNotNull);
    expect(firebase.data['ja'], isNotEmpty);
    await shot(tester, 'synchronizacia-zapnuta');
    await finish(tester);
  });

  testWidgets('odoslanie dňa ide až po potvrdení', (tester) async {
    await start(tester);
    await go(tester, 'Dnes / Týždeň / Mesiac');
    final before = redmine.posts.length;
    await tester.tap(find.textContaining('Odoslať deň'));
    await settle(tester);
    await shot(tester, 'odoslanie');
    expect(
      find.text('Po odoslaní sa už nedajú upraviť ani zmazať'),
      findsOneWidget,
    );
    await go(tester, 'Späť na úpravy');
    expect(redmine.posts.length, before);

    await tester.tap(find.textContaining('Odoslať deň'));
    await settle(tester);
    await tester.tap(find.textContaining('Odoslať a uzamknúť'));
    await settle(tester);
    // Dva záznamy, tretí je možná duplicita a bežiaci sa neposiela.
    expect(redmine.posts.length, before + 2);
    expect(find.text('Odoslané'), findsNWidgets(4));
    await finish(tester);
  });

  testWidgets('dialógy sa zmestia aj do najmenšieho okna', (tester) async {
    await start(tester, size: const Size(1040, 640));
    await go(tester, 'Dnes / Týždeň / Mesiac');
    await go(tester, 'Možná duplicita');
    expect(find.text('Je to ten istý čas?'), findsOneWidget);
    await shot(tester, 'duplicita');
    await go(tester, 'Rozhodnúť neskôr');
    await tester.tap(find.byTooltip('Upraviť záznam').first);
    await settle(tester);
    expect(find.text('Upraviť záznam'), findsWidgets);
    await shot(tester, 'uprava');
    await go(tester, 'Rozdeliť');
    await shot(tester, 'rozdelenie');
    await go(tester, 'Zrušiť');
    await go(tester, 'Neprítomnosť');
    await shot(tester, 'nepritomnost');
    await go(tester, 'Časť dňa');
    await go(tester, 'Zrušiť');
    await go(tester, 'Úlohy');
    await go(tester, 'Nová úloha');
    await shot(tester, 'nova-uloha');
    await finish(tester);
  });

  testWidgets('tmavý režim a návrat z nečinnosti', (tester) async {
    await start(tester);
    await tester.runAsync(() async {
      await app.saveSettings((s) => s.theme = AppTheme.dark);
      await db.setPref(
        'timer.heartbeat',
        '${DateTime(2026, 12, 16, 14, 18).millisecondsSinceEpoch}',
      );
      await app.timer.restore();
      await app.reload();
    });
    await settle(tester);
    expect(find.text('Boli ste preč 24 minút'), findsOneWidget);
    await shot(tester, 'necinnost-tmavy');
    await go(tester, 'Zahodiť nečinný čas');
    expect(app.timer.running, isNull);
    expect(find.text('Boli ste preč 24 minút'), findsNothing);
    await go(tester, 'Dnes / Týždeň / Mesiac');
    await shot(tester, 'den-tmavy');
    await go(tester, 'Mesiac');
    await shot(tester, 'mesiac-tmavy');
    await finish(tester);
  });
}

/// Nechá dobehnúť databázu (skutočný čas) aj animácie.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => pumpEventQueue(times: 60));
    await tester.pump(const Duration(milliseconds: 150));
  }
}
