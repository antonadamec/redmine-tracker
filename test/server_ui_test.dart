import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/server/workspaces.dart';
import 'package:redmine_tracker/ui/app.dart';

import 'fake_server.dart';
import 'helpers.dart';

void main() {
  late FakeServer server;
  late FakeDesktop desktop;
  late Workspaces workspaces;
  late List<AppDatabase> databases;

  setUpAll(loadFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => pumpEventQueue(times: 100));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> start(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final redmine = FakeRedmine();
      server = FakeServer(redmine)..approved = true;
      desktop = FakeDesktop();
      databases = [memoryDb()];
      workspaces = Workspaces(
        home: databases.first,
        desktop: desktop,
        openDatabase: (_) async {
          databases.add(memoryDb());
          return databases.last;
        },
        serverHttp: server.client,
        httpClient: redmine.client,
        poll: const Duration(milliseconds: 5),
      );
      await workspaces.init(timers: false);
    });
    await tester.pumpWidget(WorkspacesApp(workspaces: workspaces));
    await settle(tester);
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      workspaces.dispose();
      await server.close();
      await pumpEventQueue();
      for (final db in databases) {
        await db.close();
      }
    });
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('po prihlásení si appka vypýta kľúč Redmine', (tester) async {
    await start(tester);
    await tester.runAsync(() => workspaces.signIn('tracker.example.com'));
    await settle(tester);
    expect(find.text('Pripojte sa na Redmine'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'zly');
    await tester.tap(find.text('Uložiť kľúč').last);
    await settle(tester);
    expect(find.text('API kľúč nie je platný.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'dobry');
    await tester.tap(find.text('Uložiť kľúč').last);
    await settle(tester);
    expect(find.text('Pripojte sa na Redmine'), findsNothing);
    expect(workspaces.app.connected, isTrue);
    await end(tester);
  });

  testWidgets('prepnutie firmy najprv zastaví časovač', (tester) async {
    await start(tester);
    await tester.runAsync(() => workspaces.signIn('tracker.example.com'));
    await settle(tester);
    await tester.tap(find.text('Neskôr'));
    await settle(tester);
    final first = workspaces.app;
    await tester.runAsync(() => first.startIssue(issueA));
    await settle(tester);

    await tester.tap(find.byTooltip('Prepnúť firmu'));
    await settle(tester);
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<int>, 'Druhá'));
    await settle(tester);
    expect(find.text('Časovač ešte beží'), findsOneWidget);
    expect(workspaces.companyId, 1);
    await tester.tap(find.text('Zastaviť a prepnúť'));
    await settle(tester);
    expect(workspaces.companyId, 2);
    expect(workspaces.app.timer.running, isNull);
    await end(tester);
  });
}
