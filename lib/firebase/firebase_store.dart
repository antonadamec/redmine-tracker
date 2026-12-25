import '../services/sync_store.dart';
import 'firebase_client.dart';

/// Vlastná databáza Firebase. Údaje človeka sú v uzle `users/{uid}`: záznamy
/// v `entries`, spoločné nastavenia v `settings`. Po každom zápise sa zmení
/// malý uzol `signal`, ktorý ostatné zariadenia počúvajú.
class FirebaseStore implements SyncStore {
  FirebaseStore(this._client);
  final FirebaseClient _client;

  static const _now = {'.sv': 'timestamp'};

  String get _user => 'users/${_client.uid}';
  String get _entries => '$_user/entries';

  @override
  String get account => '${_client.database.host}|${_client.uid}';

  @override
  Future<void> check() async {
    if (await _client.isOpenToAnyone('users')) {
      throw const FirebaseException(
        'Databázu môže čítať ktokoľvek. Vložte do nej pravidlá z návodu '
        'a skúste to znova.',
      );
    }
    await _client.get(_entries, {'orderBy': '"at"', 'limitToLast': '1'});
  }

  @override
  Future<Object?> entries([int? since]) => _client.get(_entries, {
    'orderBy': '"at"',
    if (since != null) 'startAt': '$since',
  });

  @override
  Future<(Object?, String)> entry(String uid) =>
      _client.getWithTag('$_entries/$uid');

  @override
  Future<Object?> putEntry(String uid, String tag, Map<String, Object?> body) =>
      _client.putIfMatch('$_entries/$uid', tag, {...body, 'at': _now});

  @override
  Future<Object?> putEntries(Map<String, Map<String, Object?>> bodies) =>
      _client.patch(_entries, {
        for (final MapEntry(:key, :value) in bodies.entries)
          key: {...value, 'at': _now},
      });

  @override
  Future<void> announce(String deviceId) =>
      _client.patch('$_user/signal', {'entries': _now, 'by': deviceId});

  @override
  Future<String> settingsVersion() async =>
      '${await _client.get('$_user/signal/settings')}';

  @override
  Future<Object?> settings() => _client.get('$_user/settings');

  /// Hodnoty aj oznam idú jedným zápisom, takže oznam nemôže chýbať.
  @override
  Future<void> putSettings(Map<String, Object?> nodes, String deviceId) =>
      _client.patch(_user, {
        for (final MapEntry(:key, :value) in nodes.entries)
          'settings/$key': value,
        'signal/settings': _now,
        'signal/by': deviceId,
      });

  @override
  Stream<String?> watch() => _client.watch('$_user/signal').map(deviceOf);

  static String? deviceOf(Object? signal) =>
      signal is Map && signal['by'] is String ? signal['by'] as String : null;

  @override
  void close() => _client.close();
}
