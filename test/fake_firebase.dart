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
}

class FakeFirebase implements TestFirebase {
  final _users = <String, String>{};
  final data = <String, Map<String, Map<String, dynamic>>>{};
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
  http.Client client() => MockClient((r) async {
    if (offline) throw const SocketException('offline');
    await before?.call(r);
    return _handle(r);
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
    if (!open && (path.length < 2 || path.elementAt(1) != user)) {
      return _json({'error': 'Permission denied'}, 401);
    }
    if (path.length < 2) return _json(data.map((k, v) => MapEntry(k, true)));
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
