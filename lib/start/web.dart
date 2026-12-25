import 'dart:js_interop';

import 'package:drift/wasm.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../data/database.dart';
import '../platform/web_desktop.dart';
import '../services/app_controller.dart';
import '../ui/app.dart';
import '../ui/wide_enough.dart';

Future<void> start(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Dve karty nad jednou databázou by mali dva časovače.
    if (!await WebDesktop.claimSingleTab()) {
      runApp(
        const StartError(
          'Zatvorte túto kartu a pokračujte v tej, kde už appka beží.',
          title: 'Appka je otvorená na inej karte',
          text: '',
        ),
      );
      return;
    }
    final desktop = await WebDesktop.load();
    final result = await WasmDatabase.open(
      databaseName: 'redmine_tracker',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    if (result.chosenImplementation == WasmStorageImplementation.inMemory) {
      throw StateError(
        'Prehliadač nedovolil ukladať údaje. Súkromné okno alebo starší '
        'prehliadač nestačí.',
      );
    }
    final app = AppController(
      db: AppDatabase(result.resolvedExecutor),
      desktop: desktop,
    );
    await app.init();
    final used = ((web.Event _) => app.usedInBrowser()).toJS;
    for (final event in ['pointermove', 'pointerdown', 'keydown', 'wheel']) {
      web.window.addEventListener(event, used);
    }
    runApp(WideEnough(child: RedmineTrackerApp(app: app)));
  } catch (e) {
    runApp(StartError(e is StateError ? e.message : '$e'));
  }
}
