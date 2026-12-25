import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show DragToMoveArea;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database.dart';
import '../platform/desktop.dart';
import '../platform/window_frame.dart';
import '../platform/windows_desktop.dart';
import '../services/app_controller.dart';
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
    final app = AppController(
      db: AppDatabase(
        NativeDatabase.createInBackground(
          File(p.join(folder.path, 'tracker.sqlite')),
        ),
      ),
      desktop: desktop,
    );
    await app.init();
    desktop.attach(
      TrayActions(
        toggle: () => unawaited(app.toggle()),
        startIssue: (id) => unawaited(app.startIssue(app.issueRef(id))),
        open: desktop.showWindow,
        quit: desktop.quit,
      ),
      closeToTray: () => app.settings.closeToTray,
    );
    runApp(RedmineTrackerApp(app: app, windowButtons: buttons, dragArea: drag));
  } catch (e) {
    // Bez dát appka nemá čo robiť. Nič neprepisuje, len povie, čo sa stalo.
    runApp(StartError('$e', windowButtons: buttons, dragArea: drag));
    desktop.showWindow();
  }
}
