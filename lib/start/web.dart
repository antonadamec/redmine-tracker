import 'dart:js_interop';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/wasm.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../data/database.dart';
import '../platform/web_desktop.dart';
import '../server/server_client.dart';
import '../server/workspaces.dart';
import '../ui/app.dart';
import '../ui/wide_enough.dart';

Future<void> start(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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
    final workspaces = Workspaces(
      home: await _open('redmine_tracker'),
      desktop: desktop,
      openDatabase: _open,
    );
    await workspaces.init();
    final used = ((web.Event _) => workspaces.app.usedInBrowser()).toJS;
    for (final event in ['pointermove', 'pointerdown', 'keydown', 'wheel']) {
      web.window.addEventListener(event, used);
    }
    runApp(WideEnough(child: WorkspacesApp(workspaces: workspaces)));
  } catch (e) {
    if (e is ServerException && e.signedOut) {
      // Stránka je zo starého prihlásenia, server pošle na nové.
      return web.window.location.assign('/');
    }
    runApp(StartError(e is StateError ? e.message : '$e'));
  }
}

Future<AppDatabase> _open(String name) async {
  final result = await WasmDatabase.open(
    databaseName: name,
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
  );
  if (result.chosenImplementation == WasmStorageImplementation.inMemory) {
    throw StateError(
      'Prehliadač nedovolil ukladať údaje. Súkromné okno alebo starší '
      'prehliadač nestačí.',
    );
  }
  return AppDatabase(result.resolvedExecutor);
}
