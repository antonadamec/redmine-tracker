import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show DragToMoveArea;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database.dart';
import '../platform/desktop.dart';
import '../platform/window_frame.dart';
import '../platform/windows_desktop.dart';
import '../server/workspaces.dart';
import '../ui/app.dart';

Future<void> start(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  final desktop = WindowsDesktop.start(arguments);
  if (desktop == null) exit(0);
  final buttons = WindowButtons(desktop.window);
  Widget drag(Widget child) =>
      DragToMoveArea(window: desktop.window, child: child);
  try {
    final folder = await getApplicationSupportDirectory();
    AppDatabase open(String name) => AppDatabase(
      NativeDatabase.createInBackground(
        File(p.join(folder.path, '$name.sqlite')),
      ),
    );
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final workspaces = Workspaces(
      home: open('tracker'),
      desktop: desktop,
      openDatabase: (name) async => open(name),
    );
    await workspaces.init();
    desktop.attach(
      TrayActions(
        toggle: () => unawaited(workspaces.app.toggle()),
        startIssue: (id) {
          final app = workspaces.app;
          unawaited(app.startIssue(app.issueRef(id)));
        },
        open: desktop.showWindow,
        quit: desktop.quit,
      ),
      closeToTray: () => workspaces.app.settings.closeToTray,
    );
    runApp(
      WorkspacesApp(
        workspaces: workspaces,
        windowButtons: buttons,
        dragArea: drag,
      ),
    );
  } catch (e) {
    // Bez dát appka nemá čo robiť. Nič neprepisuje, len povie, čo sa stalo.
    runApp(StartError('$e', windowButtons: buttons, dragArea: drag));
    desktop.showWindow();
  }
}
