import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:redmine_tracker/main.dart' as tracker;
import 'package:redmine_tracker/platform/desktop.dart';
import 'package:redmine_tracker/platform/window_frame.dart';
import 'package:redmine_tracker/platform/windows_desktop.dart';

/// Spustí skutočnú appku na Windows a overí veci, ktoré sa inde nedajú.
/// Redmine nie je nastavený, na sieť sa nič neposiela. Mení uložený kľúč
/// a spúšťanie po štarte, preto patrí len na čistý počítač v CI.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('appka na Windows', (tester) async {
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tracker.main([]);
    await wait();
    expect(find.text('Appku sa nepodarilo spustiť'), findsNothing);
    expect(find.text('Otestovať pripojenie'), findsOneWidget);

    final desktop = WindowsDesktop.instance!;
    final window = desktop.window;
    expect(window.titleBarStyle, TitleBarStyle.hidden);
    expect(desktop.trayVisible, isTrue, reason: 'ikona v lište');

    // Skrytie zatvorením a návrat.
    window.show();
    await wait();
    expect(window.isVisible, isTrue);
    await tester.tap(
      find.descendant(
        of: find.byType(WindowButtons),
        matching: find.bySemanticsLabel('Zavrieť'),
      ),
    );
    await wait();
    expect(window.isVisible, isFalse, reason: 'zatvorenie len skryje');
    desktop.showWindow();
    await wait();
    expect(window.isVisible, isTrue);

    // Nečinnosť cez Windows.
    final now = DateTime.now();
    final input = desktop.lastInput(now);
    expect(input.isAfter(now), isFalse);
    expect(now.difference(input), lessThan(const Duration(days: 2)));

    // API kľúč v zabezpečenom úložisku.
    for (final secret in Secret.values) {
      await desktop.writeSecret(secret, 'skúška');
      expect(await desktop.readSecret(secret), 'skúška');
      await desktop.writeSecret(secret, null);
      expect(await desktop.readSecret(secret), isNull);
    }

    // Globálna skratka: obsadená sa druhýkrát zaregistrovať nedá.
    expect(desktop.setHotkey('Ctrl+Alt+F9', () {}), isTrue);
    expect(desktop.setHotkey(null, () {}), isTrue);

    // Spustenie po štarte Windows.
    Future<String> run() async =>
        '${(await Process.run('reg', ['query', r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run'])).stdout}';
    expect(desktop.setAutostart(true), isTrue);
    expect(await run(), contains(hiddenArgument));
    expect(desktop.setAutostart(false), isTrue);
    expect(await run(), isNot(contains(hiddenArgument)));
  });
}
