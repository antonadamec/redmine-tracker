import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/platform/desktop.dart';
import 'package:redmine_tracker/services/timer_service.dart';

/// Bez skutočných písiem by texty v testoch obrazoviek mali iné rozmery.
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

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

const issueA = IssueRef(101, 'Ukážková úloha A', 'Projekt');
const issueB = IssueRef(102, 'Ukážková úloha B', 'Projekt');

class FakeDesktop implements Desktop {
  FakeDesktop({this.apiKey, this.isBrowser = false, this.invitation});
  @override
  final bool isBrowser;
  @override
  String? invitation;
  @override
  Uri? get webAddress =>
      isBrowser ? Uri.parse('https://web.example.com/tracker/') : null;
  String? unreachable;
  @override
  Future<String?> explainUnreachable(Uri redmine) async => unreachable;
  @override
  Uri? server;
  @override
  Map<String, String> sessionHeaders = const {};
  String? left;
  @override
  void leave(String path) => left = path;
  String? apiKey, firebaseToken, serverToken, opened;
  DateTime? input;
  void Function(SessionEvent)? session;
  void Function()? hotkey;
  TrayState? tray;
  int shown = 0;

  @override
  DateTime lastInput(DateTime now) => input ?? now;
  @override
  Future<String?> readSecret(Secret secret) async => switch (secret) {
    Secret.redmineKey => apiKey,
    Secret.firebaseToken => firebaseToken,
    Secret.serverToken => serverToken,
  };
  @override
  Future<void> writeSecret(Secret secret, String? value) async =>
      switch (secret) {
        Secret.redmineKey => apiKey = value,
        Secret.firebaseToken => firebaseToken = value,
        Secret.serverToken => serverToken = value,
      };
  @override
  void openUrl(String url) => opened = url;

  /// Uložené súbory podľa názvu.
  final files = <String, Uint8List>{};
  @override
  Future<String?> saveFile(String name, String mime, Uint8List bytes) async {
    files[name] = bytes;
    return name;
  }

  @override
  String deviceName = 'PC';
  @override
  bool setHotkey(String? accelerator, void Function() onPressed) {
    hotkey = onPressed;
    return true;
  }

  @override
  bool setAutostart(bool enabled) => true;
  @override
  void onSession(void Function(SessionEvent) listener) => session = listener;
  @override
  void showWindow() => shown++;
  @override
  void quit() {}
  @override
  void updateTray(TrayState state) => tray = state;
}

/// Redmine v pamäti. Testy nikdy nejdú na skutočný server.
class FakeRedmine {
  final times = <Map<String, dynamic>>[];
  final issues = <Map<String, dynamic>>[
    for (final i in [issueA, issueB])
      {
        'id': i.id,
        'subject': i.subject,
        'project': {'id': 1, 'name': i.project},
        'tracker': {'id': 1, 'name': 'Úloha'},
        'status': {'id': 1, 'name': 'Nová'},
        'priority': {'id': 1, 'name': 'Normálna'},
      },
  ];
  final requests = <http.Request>[];
  int nextId = 9000;

  /// Umožní testu pokaziť odpoveď. null = bežné správanie.
  FutureOr<http.Response?> Function(http.Request r)? intercept;

  Iterable<http.Request> get posts => requests.where((r) => r.method == 'POST');

  http.Client client() => MockClient((r) async {
    requests.add(r);
    return await intercept?.call(r) ?? handle(r);
  });

  static http.Response json(Object body, [int code = 200]) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        code,
        headers: {'content-type': 'application/json'},
      );

  Map<String, dynamic> addTime({
    required int issue,
    required String day,
    required double hours,
    int activity = 9,
    String comment = '',
  }) {
    final t = {
      'id': nextId++,
      'issue': {'id': issue},
      'project': {'id': 1, 'name': 'Projekt'},
      'activity': {'id': activity, 'name': 'Vývoj'},
      'hours': hours,
      'comments': comment,
      'spent_on': day,
    };
    times.add(t);
    return t;
  }

  http.Response handle(http.Request r) {
    final q = r.url.queryParameters;
    http.Response page(String key, List<Map<String, dynamic>> all) {
      final offset = int.parse(q['offset'] ?? '0');
      final limit = int.parse(q['limit'] ?? '25');
      return json({
        key: all.skip(offset).take(limit).toList(),
        'total_count': all.length,
        'offset': offset,
        'limit': limit,
      });
    }

    if (r.method == 'POST' && r.url.path == '/time_entries.json') {
      final t = (jsonDecode(r.body) as Map)['time_entry'] as Map;
      return json({
        'time_entry': addTime(
          issue: t['issue_id'] as int,
          day: t['spent_on'] as String,
          hours: (t['hours'] as num).toDouble(),
          activity: t['activity_id'] as int,
          comment: t['comments'] as String,
        ),
      }, 201);
    }
    switch (r.url.path) {
      case '/users/current.json':
        return json({
          'user': {'id': 5, 'firstname': 'Test', 'lastname': 'Tester'},
        });
      case '/time_entries.json':
        return page('time_entries', [
          for (final t in times)
            if ('${t['spent_on']}'.compareTo(q['from']!) >= 0 &&
                '${t['spent_on']}'.compareTo(q['to']!) <= 0)
              t,
        ]);
      case '/issues.json':
        final ids = q['issue_id']?.split(',').toSet();
        return page('issues', [
          for (final i in issues)
            if (ids == null || ids.contains('${i['id']}')) i,
        ]);
      case '/enumerations/time_entry_activities.json':
        return json({
          'time_entry_activities': [
            {'id': 9, 'name': 'Vývoj', 'active': true},
            {'id': 10, 'name': 'Porada', 'active': true},
          ],
        });
      case '/projects.json':
        return page('projects', [
          {'id': 1, 'name': 'Projekt'},
        ]);
      case '/trackers.json':
        return json({
          'trackers': [
            {'id': 1, 'name': 'Úloha'},
          ],
        });
      case '/issue_statuses.json':
        return json({
          'issue_statuses': [
            {'id': 1, 'name': 'Nová'},
            {'id': 2, 'name': 'Rozpracovaná'},
          ],
        });
      case '/enumerations/issue_priorities.json':
        return json({
          'issue_priorities': [
            {'id': 1, 'name': 'Normálna'},
          ],
        });
    }
    return json({}, 404);
  }
}
