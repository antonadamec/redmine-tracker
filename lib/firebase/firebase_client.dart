import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../services/sync_store.dart';

class FirebaseException extends SyncException {
  const FirebaseException(
    super.message, {
    super.signedOut,
    super.denied,
    this.code = '',
  });

  /// Kód chyby prihlasovania, napríklad `EMAIL_EXISTS`.
  final String code;
}

/// Adresy prihlasovania. V testoch smerujú na emulátor.
class FirebaseHosts {
  const FirebaseHosts({
    this.identity = 'https://identitytoolkit.googleapis.com/v1',
    this.token = 'https://securetoken.googleapis.com/v1',
    this.anyDatabase = false,
  });
  final String identity, token;

  /// Povolí aj adresu databázy mimo Firebase, len pre emulátor.
  final bool anyDatabase;
}

/// Firebase cez REST API. Oficiálny balík Realtime Database na Windows nie je.
class FirebaseClient {
  FirebaseClient({
    required String databaseUrl,
    required this.apiKey,
    http.Client? httpClient,
    this.hosts = const FirebaseHosts(),
    this.timeout = const Duration(seconds: 20),
    DateTime Function()? now,
  }) : database = parseDatabaseUrl(databaseUrl, any: hosts.anyDatabase),
       _http = httpClient ?? http.Client(),
       _now = now ?? DateTime.now;

  final Uri database;
  final String apiKey;
  final FirebaseHosts hosts;
  final Duration timeout;

  final http.Client _http;
  final DateTime Function() _now;

  String? uid, refreshToken;
  String? _idToken;
  DateTime? _expires;

  /// Token sa posiela v adrese, preto len na servery Firebase.
  static Uri parseDatabaseUrl(String text, {bool any = false}) {
    final uri = Uri.tryParse(text.trim());
    final host = uri?.host.toLowerCase() ?? '';
    if (uri != null && any) return uri;
    if (uri == null ||
        uri.scheme != 'https' ||
        !(host.endsWith('.firebaseio.com') ||
            host.endsWith('.firebasedatabase.app'))) {
      throw const FirebaseException(
        'Adresa databázy má tvar https://názov.región.firebasedatabase.app '
        'alebo https://názov.firebaseio.com.',
      );
    }
    return Uri(scheme: 'https', host: host);
  }

  final _closed = Completer<void>();

  void close() {
    if (!_closed.isCompleted) _closed.complete();
    _http.close();
  }

  // ---- prihlásenie

  Future<void> signIn(String email, String password) async {
    final j = await _account('signInWithPassword', {
      'email': email,
      'password': password,
      'returnSecureToken': true,
    });
    _accept(j['idToken'], j['refreshToken'], j['localId'], j['expiresIn']);
  }

  /// Prihlási sa tokenom, ktorý vydal firemný server.
  Future<void> signInWithToken(String token) async {
    final j = await _account('signInWithCustomToken', {
      'token': token,
      'returnSecureToken': true,
    });
    // UID odpoveď nemá, server ho posiela zvlášť v ceste k uzlu.
    _accept(j['idToken'], j['refreshToken'], '', j['expiresIn']);
  }

  /// Založí účet s náhodným heslom, ktoré sa nikde neukáže. Používateľ si
  /// nastaví svoje cez [sendPasswordReset]. Prihlásenie tohto klienta nemení.
  Future<String> createUser(String email) async {
    final random = Random.secure();
    final j = await _account('signUp', {
      'email': email,
      'password': base64Url.encode([
        for (var i = 0; i < 24; i++) random.nextInt(256),
      ]),
      'returnSecureToken': true,
    });
    final uid = j['localId'];
    if (uid is! String) {
      throw const FirebaseException('Firebase poslal nečakanú odpoveď.');
    }
    return uid;
  }

  /// Firebase pošle e-mail s odkazom na nastavenie hesla.
  Future<void> sendPasswordReset(String email) => _account('sendOobCode', {
    'requestType': 'PASSWORD_RESET',
    'email': email,
  });

  Future<Map<dynamic, dynamic>> _account(String action, Object body) async {
    final r = await _send(
      http.Request(
          'POST',
          Uri.parse('${hosts.identity}/accounts:$action')
              .replace(queryParameters: {'key': apiKey}),
        )
        ..headers['content-type'] = 'application/json'
        ..headers['X-Firebase-Locale'] = 'sk'
        ..body = jsonEncode(body),
    );
    final j = _json(r) as Map? ?? const {};
    if (r.statusCode != 200) throw _authError(j);
    return j;
  }

  Future<void> _refresh() async {
    final token = refreshToken;
    if (token == null) {
      throw const FirebaseException('Prihláste sa znova.', signedOut: true);
    }
    final r = await _send(
      http.Request(
        'POST',
        Uri.parse('${hosts.token}/token')
            .replace(queryParameters: {'key': apiKey}),
      )..bodyFields = {'grant_type': 'refresh_token', 'refresh_token': token},
    );
    final j = _json(r) as Map? ?? const {};
    if (r.statusCode != 200) throw _authError(j);
    _accept(j['id_token'], j['refresh_token'], j['user_id'], j['expires_in']);
  }

  void _accept(Object? id, Object? refresh, Object? user, Object? expires) {
    if (id is! String || refresh is! String || user is! String) {
      throw const FirebaseException('Firebase poslal nečakanú odpoveď.');
    }
    _idToken = id;
    refreshToken = refresh;
    uid = user;
    final seconds = int.tryParse('$expires') ?? 3600;
    _expires = _now().add(Duration(seconds: seconds - 120));
  }

  FirebaseException _authError(Object? json) {
    final error = json is Map ? json['error'] : null;
    final text = '${error is Map ? error['message'] : error}';
    final code = text.split(RegExp(r'[ :]')).first;
    return switch (code) {
      'INVALID_LOGIN_CREDENTIALS' ||
      'EMAIL_NOT_FOUND' ||
      'INVALID_PASSWORD' ||
      'INVALID_EMAIL' => const FirebaseException(
        'E-mail alebo heslo nesedí. Používateľ musí byť pridaný '
        'v Authentication.',
      ),
      'CONFIGURATION_NOT_FOUND' ||
      'OPERATION_NOT_ALLOWED' ||
      'PASSWORD_LOGIN_DISABLED' => const FirebaseException(
        'V projekte nie je zapnuté prihlásenie e-mailom a heslom.',
      ),
      'EMAIL_EXISTS' => const FirebaseException(
        'Používateľ s týmto e-mailom už vo Firebase existuje.',
        code: 'EMAIL_EXISTS',
      ),
      'ADMIN_ONLY_OPERATION' => const FirebaseException(
        'Projekt nedovoľuje zakladať účty z appky. V Authentication, záložka '
        '„Settings“, „User actions“ povoľte vytváranie účtov.',
      ),
      'TOO_MANY_ATTEMPTS_TRY_LATER' => const FirebaseException(
        'Priveľa pokusov, skúste to neskôr.',
      ),
      'USER_DISABLED' ||
      'USER_NOT_FOUND' ||
      'TOKEN_EXPIRED' ||
      'INVALID_REFRESH_TOKEN' => const FirebaseException(
        'Prihlásenie do Firebase už neplatí, prihláste sa znova.',
        signedOut: true,
      ),
      _ when text.contains('API key') => const FirebaseException(
        'Web API kľúč nie je platný.',
      ),
      _ => const FirebaseException('Prihlásenie do Firebase sa nepodarilo.'),
    };
  }

  // ---- databáza

  Uri _uri(String path, Map<String, String> query) => database.replace(
    path: '${database.path.replaceAll(RegExp(r'/$'), '')}/$path.json',
    queryParameters: {...database.queryParameters, ...query},
  );

  Future<void> _ensureToken() async {
    final expires = _expires;
    if (_idToken == null || expires == null || !_now().isBefore(expires)) {
      await _refresh();
    }
  }

  Future<http.Response> _call(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    Object? body,
  }) async {
    await _ensureToken();
    Future<http.Response> once() {
      final request = http.Request(
        method,
        _uri(path, {...query, 'auth': _idToken!}),
      );
      request.headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      return _send(request);
    }

    var r = await once();
    if (r.statusCode == 401 && !r.body.contains('Permission denied')) {
      await _refresh();
      r = await once();
    }
    if (r.statusCode == 412) throw SyncConflict();
    if (r.statusCode == 200 || r.statusCode == 204) return r;
    throw switch (r.statusCode) {
      400 when r.body.contains('indexOn') => const FirebaseException(
        'V databáze chýbajú pravidlá z návodu, vložte ich a uložte.',
      ),
      401 || 403 => const FirebaseException(
        'Databáza odmietla prístup. Skontrolujte pravidlá z návodu a či '
        'databáza patrí k tomu istému projektu ako Web API kľúč.',
        denied: true,
      ),
      404 => const FirebaseException('Databáza na tejto adrese neexistuje.'),
      final s => FirebaseException('Databáza odpovedala chybou $s.'),
    };
  }

  Future<Object?> get(String path, [Map<String, String> query = const {}]) =>
      _call('GET', path, query: query).then(_json);

  /// Hodnota a značka verzie pre podmienený zápis.
  Future<(Object?, String)> getWithTag(String path) async {
    final r = await _call('GET', path, headers: {'X-Firebase-ETag': 'true'});
    final tag = r.headers['etag'];
    if (tag == null) {
      // Bez značky by sa dala prepísať cudzia zmena.
      throw const FirebaseException('Firebase poslal nečakanú odpoveď.');
    }
    return (_json(r), tag);
  }

  /// Zapíše, len ak sa uzol od [tag] nezmenil. Vráti zapísanú hodnotu.
  Future<Object?> putIfMatch(String path, String tag, Object body) =>
      _call('PUT', path, headers: {'if-match': tag}, body: body).then(_json);

  Future<Object?> patch(String path, Map<String, Object?> body) =>
      _call('PATCH', path, body: body).then(_json);

  /// Zmeny uzla hneď, ako nastanú (Server-Sent Events). Prvá udalosť nesie
  /// celú hodnotu, ďalšie už len to, čo sa zmenilo. Prúd skončí pri výpadku,
  /// po vypršaní prihlásenia a keď server dlhšie nič nepošle; vtedy ho treba
  /// otvoriť znova.
  Stream<Object?> watch(
    String path, {
    Duration silence = const Duration(seconds: 75),
  }) async* {
    await _ensureToken();
    // Samotné zavretie klienta otvorenú odpoveď v prehliadači neukončí.
    final request = http.AbortableRequest(
      'GET',
      _uri(path, {'auth': _idToken!}),
      abortTrigger: _closed.future,
    )..headers['accept'] = 'text/event-stream';
    final http.StreamedResponse r;
    try {
      r = await _http.send(request).timeout(timeout);
    } catch (_) {
      throw const FirebaseException('Firebase nie je dostupný.');
    }
    if (r.statusCode != 200) {
      // Nedočítaná odpoveď by držala spojenie.
      unawaited(r.stream.listen(null).cancel());
      if (r.statusCode == 401) _expires = null;
      throw FirebaseException('Databáza odpovedala chybou ${r.statusCode}.');
    }
    var event = '';
    try {
      // Server posiela keep-alive každých 30 sekúnd.
      await for (final line
          in r.stream
              .timeout(silence)
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (line.startsWith('event:')) {
          event = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          switch (event) {
            case 'put' || 'patch':
              final j = jsonDecode(line.substring(5));
              yield j is Map ? j['data'] : null;
            case 'auth_revoked':
              _expires = null;
              return;
            case 'cancel':
              return;
          }
        }
      }
    } catch (_) {
      // Pôvodná chyba by mohla obsahovať adresu s tokenom.
      throw const FirebaseException('Spojenie s Firebase sa prerušilo.');
    }
  }

  /// Či sa dá databáza čítať bez prihlásenia.
  Future<bool> isOpenToAnyone(String path) async {
    final r = await _send(http.Request('GET', _uri(path, {'shallow': 'true'})));
    return r.statusCode == 200;
  }

  Future<http.Response> _send(http.Request request) async {
    try {
      return await http.Response.fromStream(
        await _http.send(request).timeout(timeout),
      ).timeout(timeout);
    } on TimeoutException {
      throw const FirebaseException('Firebase neodpovedá.');
    } catch (_) {
      // Pôvodná chyba by mohla obsahovať adresu s tokenom.
      throw const FirebaseException('Firebase nie je dostupný.');
    }
  }

  Object? _json(http.Response r) {
    if (r.body.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      if (r.statusCode != 200) return null;
      throw const FirebaseException('Firebase poslal nečakanú odpoveď.');
    }
  }
}
