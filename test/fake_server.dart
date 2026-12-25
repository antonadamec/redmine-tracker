import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers.dart';

/// Firemný server v pamäti: jedno konto a jeho firmy. Skutočný je v `server/`,
/// jeho správanie overujú testy tam.
class FakeServer {
  FakeServer(this.redmine);
  final FakeRedmine redmine;

  static const base = 'https://tracker.example.com/';

  final companies = <Map<String, Object?>>[
    newCompany(1, 'Prvá'),
    newCompany(2, 'Druhá'),
  ];
  static Map<String, Object?> newCompany(int id, String name) => {
    'id': id,
    'name': name,
    'active': true,
    'pending': false,
    'admin': false,
    'redmineUrl': 'https://redmine.example.com',
    'redmineKey': false,
  };

  final tokens = <String>{};
  final entries = <int, Map<String, Map<String, Object?>>>{};
  final settings = <int, Map<String, Object?>>{};
  final _versions = <int, int>{}, _settingsVersions = <int, int>{};
  final _live = <StreamController<List<int>>>[];
  bool approved = false, down = false;
  int polls = 0;

  static http.Response _json(Object? body, [int code = 200]) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        code,
        headers: {'content-type': 'application/json'},
      );

  /// Otvorené spojenia s oznamami.
  int get listening => _live.length;

  http.Client client() => MockClient.streaming((request, body) async {
    if (down) throw http.ClientException('offline');
    if (request.url.path == '/.well-known/mercure') {
      final live = StreamController<List<int>>();
      _live.add(live);
      unawaited(
        (request as http.Abortable).abortTrigger!.then((_) {
          if (!_live.remove(live) || live.isClosed) return null;
          live.addError(http.RequestAbortedException());
          return live.close();
        }),
      );
      return http.StreamedResponse(live.stream, 200);
    }
    final r = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = await body.toBytes();
    final response = await _handle(r);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  });

  void _signal(String device) {
    for (final live in _live) {
      live.add(utf8.encode('data: ${jsonEncode({'by': device})}\n\n'));
    }
  }

  Future<void> close() async {
    for (final live in _live) {
      unawaited(live.close());
    }
  }

  Map<String, Object?> get _me => {
    'user': {'id': 7, 'name': 'Jana', 'email': 'jana@example.com'},
    'companies': companies,
  };

  Future<http.Response> _handle(http.Request r) async {
    final path = r.url.path.replaceFirst('/api/v1/', '');
    final body = r.body.isEmpty ? null : jsonDecode(r.body) as Map;
    if (path == 'connect') {
      return _json({
        'secret': 'tajomstvo',
        'code': 'ABCD-EFGH-JKLM',
        'url': '${base}pripojit/ABCD-EFGH-JKLM',
        'minutes': 15,
      });
    }
    if (path == 'connect/token') {
      polls++;
      if (!approved) return _json(null, 202);
      final token = 'token-${tokens.length}';
      tokens.add(token);
      return _json({'token': token});
    }
    final token = r.headers['authorization']?.replaceFirst('Bearer ', '');
    if (!tokens.contains(token)) return _json({'message': 'Neprihlásený'}, 401);
    if (path == 'me') return _json(_me);
    if (path == 'device') {
      tokens.remove(token);
      return http.Response('', 204);
    }
    if (path == 'companies/join') {
      if (body!['key'] != 'ABCD-ABCD-ABCD') {
        return _json({'message': 'Firmu s týmto kľúčom sme nenašli.'}, 422);
      }
      companies.add({
        ...newCompany(3, 'Tretia'),
        'active': false,
        'pending': true,
      });
      return _json(_me);
    }
    final parts = path.split('/');
    final id = int.parse(parts[1]), rest = parts.skip(2).join('/');
    final company = companies.firstWhere((c) => c['id'] == id);
    if (company['active'] != true) {
      return _json({'message': 'Do tejto firmy nemáte prístup.'}, 403);
    }
    final all = entries[id] ??= {}, mine = settings[id] ??= {};
    Map<String, Object?> write(String uid, Map<dynamic, dynamic> node) {
      final at = _versions[id] = (_versions[id] ?? 0) + 1;
      return all[uid] = {...node.cast<String, Object?>(), 'at': at};
    }

    switch ((r.method, rest)) {
      case ('GET', 'entries'):
        final since = int.parse(r.url.queryParameters['since'] ?? '0');
        return _json({
          for (final MapEntry(:key, :value) in all.entries)
            if ((value['at'] as int) >= since) key: value,
        });
      case ('POST', 'entries'):
        final nodes = (body!['entries'] as Map).cast<String, Map>();
        final written = {
          for (final MapEntry(:key, :value) in nodes.entries)
            key: write(key, value),
        };
        _signal((nodes.values.last['device'] as Map)['id'] as String);
        return _json(written);
      case ('GET', 'settings/version'):
        return _json({'version': _settingsVersions[id] ?? 0});
      case ('GET', 'settings'):
        return _json(mine);
      case ('PATCH', 'settings'):
        mine.addAll((body!['values'] as Map).cast());
        _settingsVersions[id] = (_settingsVersions[id] ?? 0) + 1;
        _signal(body['device'] as String);
        return _json({'version': _settingsVersions[id]});
      case ('GET', 'live'):
        return _json({
          'type': 'server',
          'path': '/.well-known/mercure?match=x',
          'token': 'oznamy',
        });
      case ('PUT', 'redmine-key'):
        if (body!['key'] != 'dobry') {
          return _json({'message': 'API kľúč nie je platný.'}, 422);
        }
        company['redmineKey'] = true;
        return _json({'name': 'Test Tester'});
    }
    if (rest.startsWith('entries/')) {
      final uid = rest.substring(8);
      if (r.method == 'GET') return _json(all[uid]);
      final expected = int.parse(r.headers['if-match']!);
      if ((all[uid]?['at'] ?? 0) != expected) return _json({}, 412);
      final written = write(uid, body!);
      _signal((body['device'] as Map)['id'] as String);
      return _json(written);
    }
    if (rest.startsWith('redmine/')) {
      if (company['redmineKey'] != true) {
        return _json({'message': 'Zadajte svoj API kľúč z Redmine.'}, 409);
      }
      final inner =
          http.Request(r.method, r.url.replace(path: '/${rest.substring(8)}'))
            ..headers['content-type'] = 'application/json; charset=utf-8'
            ..bodyBytes = r.bodyBytes;
      final answer =
          await redmine.intercept?.call(inner) ?? redmine.handle(inner);
      return http.Response.bytes(
        answer.bodyBytes,
        answer.statusCode,
        headers: {...answer.headers, 'x-redmine-response': '1'},
      );
    }
    return _json({'message': 'Not found'}, 404);
  }
}
