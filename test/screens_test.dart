import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/services/app_controller.dart';
import 'package:redmine_tracker/ui/app.dart';
import 'package:redmine_tracker/ui/wide_enough.dart';
import 'package:redmine_tracker/ui/widgets.dart';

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
    bool browser = false,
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
        ..addTime(
          issue: 102,
          day: '2026-12-16',
          hours: .75,
          comment: 'rmapp:Zápis z doterajšieho trackera;11:10:00-11:55:00',
        )
        ..addTime(issue: 102, day: '2026-12-16', hours: .33);
      app = AppController(
        db: db,
        desktop: FakeDesktop(isBrowser: browser),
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
    final root = RedmineTrackerApp(app: app);
    await tester.pumpWidget(browser ? WideEnough(child: root) : root);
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
    await tester.tapOnText(find.textRange.ofSubstring('#101').first);
    expect(
      (app.desktop as FakeDesktop).opened,
      'https://redmine.example.com/issues/101',
    );
    await go(tester, 'Stav');
    await tester.tap(find.text('Nová').last);
    await settle(tester);
    await tester.tap(find.text('Rozpracovaná'));
    await settle(tester);
    expect(app.settings.filter.status, '1|2');
    await shot(tester, 'stavy');
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    expect(find.text('Nová, Rozpracovaná'), findsOneWidget);
    await go(tester, 'Dnes / Týždeň / Mesiac');
    expect(find.text('Streda 16. decembra'), findsOneWidget);
    expect(find.text('Možná duplicita'), findsOneWidget);
    expect(find.text('V Redmine, už sa nedá upraviť'), findsOneWidget);
    expect(find.text('11:10–11:55'), findsOneWidget);
    await shot(tester, 'den');
    await go(tester, 'Týždeň');
    await shot(tester, 'tyzden');
    await go(tester, 'Mesiac');
    expect(find.text('December 2026'), findsOneWidget);
    await shot(tester, 'mesiac');
    await go(tester, 'Nastavenia');
    await shot(tester, 'nastavenia');
    await go(tester, 'Pracovný fond');
    await tester.ensureVisible(find.text('Vybrať úlohu').first);
    await settle(tester);
    await go(tester, 'Vybrať úlohu');
    await tester.tap(find.text(issueB.subject).last);
    await settle(tester);
    expect(app.absenceTypes.first.issueId, 102);
    await shot(tester, 'fond');
    await tester.tap(find.text('Pridať záznam').first);
    await settle(tester);
    expect(find.text('Dovolenka'), findsNWidgets(2));
    expect(find.text('8:00'), findsWidgets);
    await shot(tester, 'zaznam-nepritomnosti');
    await go(tester, 'Zrušiť');
    await tester.tap(find.text('Pridať záznam').at(1));
    await settle(tester);
    expect(find.text('Pridať neprítomnosť'), findsOneWidget);
    await go(tester, 'Zrušiť');
    await tester.drag(find.text('Dni pracovného pokoja'), const Offset(0, 900));
    await settle(tester);
    await go(tester, 'Synchronizácia');
    expect(find.text('Ako si pripraviť databázu'), findsOneWidget);
    await shot(tester, 'synchronizacia');
    await tester.enterText(find.byType(TextField).at(0), firebase.url);
    await tester.enterText(find.byType(TextField).at(1), 'web-kluc');
    await tester.enterText(find.byType(TextField).at(2), 'ja@example.com');
    await tester.enterText(find.byType(TextField).at(3), 'zle');
    await tester.ensureVisible(find.text('Prihlásiť a zapnúť'));
    await settle(tester);
    await go(tester, 'Prihlásiť a zapnúť');
    expect(find.textContaining('heslo nesedí'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(3), 'heslo');
    await tester.ensureVisible(find.text('Prihlásiť a zapnúť'));
    await settle(tester);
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

  testWidgets('čas cez polnoc sa potvrdí a uloží ako dva záznamy', (
    tester,
  ) async {
    await start(tester);
    await go(tester, 'Dnes / Týždeň / Mesiac');
    await go(tester, 'Pridať záznam');
    final before = app.rowsFor(DateTime.utc(2026, 12, 16)).length;
    await tester.tap(find.text('Vyberte úlohu'));
    await settle(tester);
    await go(tester, issueB.subject);
    Finder field(String label) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Labeled)),
      matching: find.byType(TextField),
    );
    // Klik do poľa označí obsah, písanie ho prepíše.
    await tester.tap(field('Od'), kind: PointerDeviceKind.mouse);
    await settle(tester);
    final from = tester.widget<TextField>(field('Od')).controller!;
    expect(from.selection.textInside(from.text), from.text);
    await tester.enterText(field('Od'), '22:30');
    await tester.enterText(field('Do'), '11:00');
    await settle(tester);
    expect(find.text('Do (ďalší deň)'), findsOneWidget);
    expect(find.textContaining('dlhšie ako 12 hodín'), findsOneWidget);
    await tester.enterText(field('Do (ďalší deň)'), '01:15');
    await settle(tester);
    expect(find.text('2:45'), findsOneWidget);
    expect(find.textContaining('dlhšie ako 12 hodín'), findsNothing);
    await shot(tester, 'polnoc');
    await tester.tap(find.byTooltip('Vybrať čas').last);
    await settle(tester);
    expect(find.text('01:15 ďalší deň  (2:45)'), findsOneWidget);
    await shot(tester, 'vyber-casu');
    await go(tester, '01:30 ďalší deň  (3:00)');
    await tester.tap(find.byTooltip('Vybrať z kalendára'));
    await settle(tester);
    await shot(tester, 'kalendar');
    await go(tester, '15');
    await go(tester, 'Uložiť');
    expect(find.text('Uložiť tento čas?'), findsOneWidget);
    await shot(tester, 'polnoc-potvrdenie');
    await go(tester, 'Áno, uložiť');
    expect(find.text('Uložiť tento čas?'), findsNothing);
    List<int> own(int day) => [
      for (final r in app.rowsFor(DateTime.utc(2026, 12, day)))
        if (r.entry != null) r.minutes,
    ];
    expect(own(15), [90]);
    expect(own(16).first, 90);
    expect(app.rowsFor(DateTime.utc(2026, 12, 16)).length, before + 1);
    await finish(tester);
  });

  testWidgets('na webe správca založí firmu a pridá používateľa', (
    tester,
  ) async {
    await start(tester, browser: true);
    await go(tester, 'Nastavenia');
    expect(find.text('Spustiť po štarte Windows'), findsNothing);
    await shot(tester, 'web-nastavenia');
    tester.view.physicalSize = const Size(600, 900);
    await settle(tester);
    expect(tester.getSize(find.byType(Shell)).width, WideEnough.width);
    expect(find.text('Pripojenie'), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 900);
    await settle(tester);
    await go(tester, 'Synchronizácia');
    await go(tester, 'Celofiremné použitie');
    expect(find.text('Odkaz od správcu'), findsOneWidget);
    await shot(tester, 'web-firma-prihlasenie');
    await go(tester, 'Zakladám firemnú databázu');
    await tester.enterText(find.byType(TextField).at(0), firebase.url);
    await tester.enterText(find.byType(TextField).at(1), 'web-kluc');
    await tester.enterText(find.byType(TextField).at(2), 'ja@example.com');
    await tester.enterText(find.byType(TextField).at(3), 'heslo');
    await tester.ensureVisible(find.text('Prihlásiť a zapnúť'));
    await settle(tester);
    await go(tester, 'Prihlásiť a zapnúť');
    expect(find.text('Ešte sa urobte správcom'), findsOneWidget);
    expect(find.text('Správa firmy'), findsNothing);
    await shot(tester, 'web-firma-zalozenie');
    await firebase.console('admins/ja', true);
    await tester.ensureVisible(find.text('Overiť'));
    await settle(tester);
    await go(tester, 'Overiť');
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await settle(tester);
    await go(tester, 'Správa firmy');
    await tester.enterText(find.byType(TextField).at(0), 'Ukážková firma');
    await go(tester, 'Zapnúť celofiremné použitie');
    expect(app.company?.name, 'Ukážková firma');
    expect(app.company?.redmineUrl, 'https://redmine.example.com');
    expect(
      find.textContaining('https://web.example.com/tracker/#firma='),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).at(2), 'kolega@example.com');
    await go(tester, 'Pridať používateľa');
    expect(find.text('kolega@example.com'), findsOneWidget);
    expect(firebase.resets, ['kolega@example.com']);
    await shot(tester, 'web-sprava-firmy');
    await go(tester, 'Odobrať prístup');
    expect(find.text('bez prístupu'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('export mesiaca s výberom úloh', (tester) async {
    await start(tester, size: const Size(1040, 640));
    await go(tester, 'Export');
    expect(find.text('Výkaz za december 2026'), findsOneWidget);
    expect(find.textContaining('Vynechané: bežiaci časovač'), findsOneWidget);
    await shot(tester, 'export');
    await go(tester, 'Pridať úlohu');
    await shot(tester, 'export-okrem');
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.tap(find.byType(CheckboxListTile).last);
    await settle(tester);
    await go(tester, 'Použiť výber');
    expect(find.byTooltip('Odobrať zo zoznamu'), findsNWidgets(2));
    await shot(tester, 'export-okrem-vybrane');
    final files = (app.desktop as FakeDesktop).files;
    for (final f in ['Excel', 'CSV']) {
      await go(tester, f);
    }
    expect(files.keys, ['vykaz-2026-12.xlsx', 'vykaz-2026-12.csv']);
    expect(find.text('Uložené: vykaz-2026-12.csv'), findsOneWidget);
    await go(tester, 'Len vybrané');
    expect(find.text('Pridajte aspoň jednu úlohu.'), findsOneWidget);
    await go(tester, 'CSV');
    expect(files.length, 2);
    // Výber prežije prechod na inú obrazovku, starší mesiac sa dotiahne.
    await go(tester, 'Úlohy');
    await go(tester, 'Export');
    await go(tester, 'Všetky');
    expect(find.byTooltip('Odobrať zo zoznamu'), findsNWidgets(2));
    redmine.addTime(issue: 101, day: '2026-09-02', hours: 1);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Predošlý mesiac'));
      await settle(tester);
    }
    expect(find.text('Výkaz za september 2026'), findsOneWidget);
    expect(find.textContaining('1 záznam, z Redmine načítané'), findsOneWidget);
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
    await go(tester, 'Export');
    await shot(tester, 'export-tmavy');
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
