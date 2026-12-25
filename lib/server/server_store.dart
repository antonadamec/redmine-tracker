import 'dart:async';

import 'package:http/http.dart' as http;

import '../firebase/firebase_client.dart';
import '../firebase/firebase_store.dart';
import '../services/sync_store.dart';
import 'server_client.dart';

/// Údaje človeka v jednej firme na firemnom serveri. Zmeny oznamuje server
/// sám, alebo cez Firebase, ak ho správca firmy pripojil. Údaje idú vždy len
/// cez server.
class ServerStore implements SyncStore {
  ServerStore(this._server, this.companyId, this.userId, {this.firebaseHttp});
  final ServerClient _server;
  final int companyId, userId;
  final http.Client Function()? firebaseHttp;

  /// Ukončí spojenie s oznamami. Prehliadač ich na jeden server dovolí len
  /// pár, preto nesmie ostať otvorené po odchode z firmy.
  Completer<void> _leave = Completer();

  String get _path => 'companies/$companyId';

  @override
  String get account => '${_server.base.authority}|$companyId|$userId';

  @override
  Future<void> check() async {}

  @override
  Future<Object?> entries([int? since]) => _server.call(
    'GET',
    '$_path/entries',
    query: since == null ? null : {'since': '$since'},
  );

  @override
  Future<(Object?, String)> entry(String uid) async {
    final value = await _server.call('GET', '$_path/entries/$uid');
    return (value, value is Map ? '${value['at']}' : '0');
  }

  @override
  Future<Object?> putEntry(String uid, String tag, Map<String, Object?> body) =>
      _server.call(
        'PUT',
        '$_path/entries/$uid',
        extra: {'If-Match': tag},
        body: body,
      );

  @override
  Future<Object?> putEntries(Map<String, Map<String, Object?>> bodies) =>
      _server.call('POST', '$_path/entries', body: {'entries': bodies});

  @override
  Future<void> announce(String deviceId) async {}

  @override
  Future<String> settingsVersion() async {
    final j = await _server.call('GET', '$_path/settings/version');
    return '${(j as Map)['version']}';
  }

  @override
  Future<Object?> settings() => _server.call('GET', '$_path/settings');

  @override
  Future<void> putSettings(Map<String, Object?> nodes, String deviceId) =>
      _server.call(
        'PATCH',
        '$_path/settings',
        body: {'device': deviceId, 'values': nodes},
      );

  @override
  Stream<String?> watch() async* {
    close();
    final leave = _leave = Completer<void>();
    final live = await _server.call('GET', '$_path/live') as Map;
    if (live['type'] == 'firebase') {
      final client = FirebaseClient(
        databaseUrl: live['database'] as String,
        apiKey: live['apiKey'] as String,
        httpClient: firebaseHttp?.call(),
      );
      unawaited(leave.future.whenComplete(client.close));
      await client.signInWithToken(live['token'] as String);
      yield* client.watch(live['path'] as String).map(FirebaseStore.deviceOf);
    } else {
      yield* _server
          .watch(
            live['path'] as String,
            live['token'] as String,
            until: leave.future,
          )
          .map(FirebaseStore.deviceOf);
    }
  }

  @override
  void close() {
    if (!_leave.isCompleted) _leave.complete();
  }
}
