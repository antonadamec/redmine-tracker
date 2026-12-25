import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:redmine_tracker/firebase/firebase_client.dart';

/// Firebase pre testy: v pamäti, alebo s `FIREBASE_EMULATOR=1` skutočný
/// emulátor (tool/firebase), aby bolo isté, že sa oba správajú rovnako.
abstract class TestFirebase {
  factory TestFirebase() => Platform.environment['FIREBASE_EMULATOR'] == '1'
      ? _Emulator()
      : FakeFirebase();

  String get url;
  FirebaseHosts get hosts;
  http.Client client();
  Future<void> addUser(String email, String password);

  /// Zápis mimo pravidiel, ako keď ho niekto urobí v konzole. null zmaže.
  Future<void> console(String path, Object? value);
}

class _Emulator implements TestFirebase {
  static const _auth = 'http://127.0.0.1:9099';
  @override
  final url = 'http://127.0.0.1:9000/?ns=demo-tracker-default-rtdb';
  @override
  final hosts = const FirebaseHosts(
    identity: '$_auth/identitytoolkit.googleapis.com/v1',
    token: '$_auth/securetoken.googleapis.com/v1',
    anyDatabase: true,
  );
  @override
  http.Client client() => http.Client();
  @override
  Future<void> addUser(String email, String password) async {
    final r = await http.post(
      Uri.parse('${hosts.identity}/accounts:signUp?key=test'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (r.statusCode != 200 && !r.body.contains('EMAIL_EXISTS')) {
      throw StateError(r.body);
    }
  }

  @override
  Future<void> console(String path, Object? value) async {
    final r = await http.put(
      Uri.parse(
        'http://127.0.0.1:9000/$path.json?ns=demo-tracker-default-rtdb',
      ),
      headers: {'authorization': 'Bearer owner'},
      body: jsonEncode(value),
    );
    if (r.statusCode != 200) throw StateError(r.body);
  }
}

class FakeFirebase implements TestFirebase {
  final _users = <String, String>{};
  final data = <String, Map<String, Map<String, dynamic>>>{};

  /// Firemná časť: company, admins, members.
  final tree = <String, Map<String, dynamic>>{};

  /// Komu odišiel e-mail na nastavenie hesla.
  final resets = <String>[];

  /// Zvyšok vetvy používateľa: signal a settings.
  final shared = <String, Map<String, Map<String, dynamic>>>{};
  final _listeners = <(String, StreamController<List<int>>)>[];

  /// Koľko zariadení práve počúva zmeny.
  int get listening => _listeners.length;

  /// Preruší všetky otvorené prúdy.
  void dropStreams() {
    for (final (_, c) in [..._listeners]) {
      unawaited(c.close());
    }
  }

  http.StreamedResponse _listen(http.BaseRequest r) {
    final [_, user, branch] = r.url.path
        .replaceFirst('.json', '')
        .split('/')
        .skip(1)
        .toList();
    final auth = '${r.url.queryParameters['auth']}'.replaceFirst('id-', '');
    if (auth.split('@').first != user) {
      return http.StreamedResponse(const Stream.empty(), 401);
    }
    final c = StreamController<List<int>>();
    final entry = (user, c);
    _listeners.add(entry);
    c.onCancel = () => _listeners.remove(entry);
    _event(c, 'put', shared[user]?[branch]);
    return http.StreamedResponse(c.stream, 200);
  }

  void _event(StreamController<List<int>> c, String name, Object? data) =>
      c.add(
        utf8.encode(
          'event: $name\ndata: ${jsonEncode({'path': '/', 'data': data})}\n\n',
        ),
      );

  /// Zápis do signal a settings, jednotlivo aj viacerými cestami naraz.
  http.Response _share(http.Request r, String user, String prefix) {
    final node = shared.putIfAbsent(user, () => {});
    if (r.method == 'GET') {
      final [branch, ...rest] = prefix.split('/');
      return _json(rest.isEmpty ? node[branch] : node[branch]?[rest.single]);
    }
    final signal = <String, dynamic>{};
    for (final MapEntry(:key, :value) in _resolve(jsonDecode(r.body)).entries) {
      final [branch, name] = (prefix.isEmpty ? key : '$prefix/$key').split('/');
      node.putIfAbsent(branch, () => {})[name] = value;
      if (branch == 'signal') signal[name] = value;
    }
    if (signal.isNotEmpty) {
      for (final (u, c) in _listeners) {
        if (u == user) _event(c, 'patch', signal);
      }
    }
    return _json(const {});
  }

  int _clock = 1766000000000;
  bool offline = false, open = false, indexed = true;
  int refreshes = 0;

  /// Zavolá sa tesne pred vybavením požiadavky.
  Future<void> Function(http.Request r)? before;

  @override
  final url = 'https://test.europe-west1.firebasedatabase.app';
  @override
  final hosts = const FirebaseHosts();
  @override
  Future<void> addUser(String email, String password) async =>
      _users[email] = password;
  @override
  Future<void> console(String path, Object? value) async {
    final [root, key] = path.split('/');
    _set(root, {key: value});
  }

  void _set(String root, Map<dynamic, dynamic> values) {
    final node = tree.putIfAbsent(root, () => {});
    for (final MapEntry(:key, :value) in values.entries) {
      value == null ? node.remove(key) : node['$key'] = value;
    }
    if (node.isEmpty) tree.remove(root);
  }

  bool _admin(String user) => tree['admins']?[user] == true;
  bool _member(String user) =>
      _admin(user) || (tree['members']?[user] as Map?)?['active'] == true;

  http.Response _company(http.Request r, List<String> path, String user) {
    final admin = _admin(user), root = path.first;
    final denied = _json({'error': 'Permission denied'}, 401);
    if (r.method == 'GET') {
      final ok = switch (root) {
        'company' => !tree.containsKey('company') || _member(user),
        'admins' => admin || path.length > 1 && path[1] == user,
        _ => admin,
      };
      if (!ok) return denied;
      return _json(path.length == 1 ? tree[root] : tree[root]?[path[1]]);
    }
    final body = jsonDecode(r.body) as Map;
    if (!admin || root == 'admins' && body.containsKey(user)) return denied;
    _set(
      root,
      path.length == 1
          ? body
          : {
              path[1]: {...?tree[root]?[path[1]] as Map?, ...body},
            },
    );
    return _json(body);
  }

  @override
  http.Client client() => MockClient.streaming((r, body) async {
    if (offline) throw const SocketException('offline');
    if (r.headers['accept'] == 'text/event-stream') return _listen(r);
    final request = http.Request(r.method, r.url)
      ..headers.addAll(r.headers)
      ..bodyBytes = await body.toBytes();
    await before?.call(request);
    final response = _handle(request);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  });

  http.Response _json(
    Object? body, [
    int code = 200,
    Map<String, String> h = const {},
  ]) => http.Response.bytes(utf8.encode(jsonEncode(body)), code, headers: h);

  String _tag(Object? v) =>
      v == null ? 'null_etag' : '${jsonEncode(v).hashCode}';

  Map<String, dynamic> _resolve(Object? body) => {
    for (final MapEntry(:key, :value) in (body as Map).entries)
      '$key': value is Map && value['.sv'] == 'timestamp' ? ++_clock : value,
  };

  http.Response _handle(http.Request r) {
    final q = r.url.queryParameters;
    if (r.url.host == 'identitytoolkit.googleapis.com') {
      final j = jsonDecode(r.body) as Map;
      if (q['key'] == 'zly') {
        return _json({
          'error': {
            'message': 'API key not valid. Please pass a valid API key.',
          },
        }, 400);
      }
      if (r.url.path.endsWith('accounts:signUp')) {
        if (_users.containsKey(j['email'])) {
          return _json({
            'error': {'message': 'EMAIL_EXISTS'},
          }, 400);
        }
        _users['${j['email']}'] = '${j['password']}';
        return _json({'localId': '${j['email']}'.split('@').first});
      }
      if (r.url.path.endsWith('accounts:sendOobCode')) {
        resets.add('${j['email']}');
        return _json({'email': j['email']});
      }
      if (_users[j['email']] != j['password']) {
        return _json({
          'error': {'message': 'INVALID_LOGIN_CREDENTIALS'},
        }, 400);
      }
      return _json({
        'idToken': 'id-${j['email']}',
        'refreshToken': 'refresh-${j['email']}',
        'localId': '${j['email']}'.split('@').first,
        'expiresIn': '3600',
      });
    }
    if (r.url.host == 'securetoken.googleapis.com') {
      refreshes++;
      final email = r.bodyFields['refresh_token']!.substring(8);
      if (!_users.containsKey(email)) {
        return _json({
          'error': {'message': 'USER_NOT_FOUND'},
        }, 400);
      }
      return _json({
        'id_token': 'id-$email',
        'refresh_token': 'refresh-$email',
        'user_id': email.split('@').first,
        'expires_in': '3600',
      });
    }

    final path = r.url.path.replaceFirst('.json', '').split('/').skip(1);
    final user = '${q['auth']}'.replaceFirst('id-', '').split('@').first;
    if (const {'company', 'admins', 'members'}.contains(path.first)) {
      return _company(r, path.toList(), user);
    }
    if (!open && tree.containsKey('company') && !_member(user)) {
      return _json({'error': 'Permission denied'}, 401);
    }
    if (!open && (path.length < 2 || path.elementAt(1) != user)) {
      return _json({'error': 'Permission denied'}, 401);
    }
    if (path.length < 2) return _json(data.map((k, v) => MapEntry(k, true)));
    final below = path.skip(2).join('/');
    if (below != 'entries' && !below.startsWith('entries/')) {
      return _share(r, path.elementAt(1), below);
    }
    final node = data.putIfAbsent(path.elementAt(1), () => {});
    if (path.length == 3) {
      if (r.method == 'PATCH') {
        final written = {
          for (final MapEntry(:key, :value)
              in (jsonDecode(r.body) as Map).entries)
            '$key': node['$key'] = _resolve(value),
        };
        return _json(written);
      }
      if (q.containsKey('orderBy') && !indexed) {
        return _json({
          'error':
              'Index not defined, add ".indexOn": "at", for path "/users", '
              'to the rules',
        }, 400);
      }
      final from = int.parse(q['startAt'] ?? '0');
      final found = {
        for (final MapEntry(:key, :value) in node.entries)
          if ((value['at'] as int) >= from) key: value,
      };
      return _json(found);
    }
    final id = path.elementAt(3);
    if (r.method == 'PUT') {
      if (r.headers['if-match'] != _tag(node[id])) return _json(node[id], 412);
      return _json(node[id] = _resolve(jsonDecode(r.body)));
    }
    return _json(node[id], 200, {'etag': _tag(node[id])});
  }
}
