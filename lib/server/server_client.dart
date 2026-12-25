import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../services/sync_store.dart';

class ServerException extends SyncException {
  const ServerException(
    super.message, {
    super.signedOut,
    super.denied,
    this.status = 0,
  });

  /// 0 = server neodpovedal.
  final int status;
}

/// Firma prihláseného človeka.
class ServerCompany {
  const ServerCompany({
    required this.id,
    required this.name,
    this.active = false,
    this.pending = false,
    this.admin = false,
    this.redmineUrl,
    this.redmineKey = false,
  });

  factory ServerCompany.fromJson(Map<dynamic, dynamic> j) => ServerCompany(
    id: j['id'] as int,
    name: j['name'] as String,
    active: j['active'] == true,
    pending: j['pending'] == true,
    admin: j['admin'] == true,
    redmineUrl: j['redmineUrl'] as String?,
    redmineKey: j['redmineKey'] == true,
  );

  final int id;
  final String name;

  /// Bez prístupu je vidno len názov. [pending] = žiadosť čaká na správcu.
  final bool active, pending, admin;

  /// null = správca firmy adresu ešte nenastavil.
  final String? redmineUrl;

  /// Človek už zadal svoj API kľúč. Uložený je len na serveri.
  final bool redmineKey;

  ServerCompany withKey() => ServerCompany(
    id: id,
    name: name,
    active: active,
    pending: pending,
    admin: admin,
    redmineUrl: redmineUrl,
    redmineKey: true,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'active': active,
    'pending': pending,
    'admin': admin,
    'redmineUrl': redmineUrl,
    'redmineKey': redmineKey,
  };
}

/// Prihlásené konto a jeho firmy.
class ServerAccount {
  const ServerAccount({
    required this.id,
    required this.email,
    required this.companies,
  });

  factory ServerAccount.fromJson(Map<dynamic, dynamic> j) {
    final user = j['user'] as Map;
    return ServerAccount(
      id: user['id'] as int,
      email: user['email'] as String,
      companies: [
        for (final c in j['companies'] as List)
          ServerCompany.fromJson(c as Map),
      ],
    );
  }

  final int id;
  final String email;
  final List<ServerCompany> companies;

  Map<String, Object?> toJson() => {
    'user': {'id': id, 'email': email},
    'companies': [for (final c in companies) c.toJson()],
  };
}

/// Prihlásenie, ktoré čaká na potvrdenie v prehliadači.
class ServerConnect {
  const ServerConnect(this.secret, this.code, this.url);
  final String secret, code, url;
}

/// API firemného servera (`server/` v tomto repozitári).
class ServerClient {
  ServerClient(
    this.base, {
    this.token,
    http.Client? httpClient,
    this.sessionHeaders,
    this.timeout = const Duration(seconds: 20),
  }) : _http = httpClient ?? http.Client();

  final Uri base;

  /// null na webe, tam platí prihlásenie z prehliadača.
  String? token;

  /// Hlavičky, ktorými web dokáže, že zápis nepochádza z cudzej stránky.
  final Map<String, String> Function()? sessionHeaders;
  final Duration timeout;
  final http.Client _http;

  static Uri parseUrl(String input) {
    var s = input.trim();
    if (!s.contains('://')) s = 'https://$s';
    final uri = Uri.tryParse(s);
    if (uri == null ||
        uri.host.isEmpty ||
        !const {'http', 'https'}.contains(uri.scheme)) {
      throw const ServerException('Adresa servera nie je platná.');
    }
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: '/',
    );
  }

  void close() => _http.close();

  Map<String, String> get headers => {
    if (token case final token?)
      'Authorization': 'Bearer $token'
    else
      ...?sessionHeaders?.call(),
  };

  Uri api(String path, [Map<String, String>? query]) =>
      base.replace(path: '/api/v1/$path', queryParameters: query);

  Future<Object?> call(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String> extra = const {},
    Object? body,
  }) async => (await _call(method, path, query, extra, body)).$2;

  Future<(int, Object?)> _call(
    String method,
    String path, [
    Map<String, String>? query,
    Map<String, String> extra = const {},
    Object? body,
  ]) async {
    final request = http.Request(method, api(path, query))
      // Presmerovanie by mohlo poslať prihlásenie na iný server.
      ..followRedirects = false
      ..headers.addAll({'Accept': 'application/json', ...headers, ...extra});
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..body = jsonEncode(body);
    }
    final http.Response r;
    try {
      r = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } catch (_) {
      throw const ServerException('Firemný server nie je dostupný.');
    }
    if (r.statusCode == 412) throw SyncConflict();
    Object? json;
    try {
      json = r.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      throw ServerException(
        'Na tejto adrese neodpovedá firemný server.',
        status: r.statusCode,
      );
    }
    if (r.statusCode < 300) return (r.statusCode, json);
    throw error(r.statusCode, json);
  }

  static ServerException error(int status, Object? json) => switch (status) {
    401 || 419 => ServerException(
      'Prihlásenie na firemný server už neplatí, prihláste sa znova.',
      signedOut: true,
      status: status,
    ),
    < 400 => ServerException(
      'Adresa presmerúva inam. Zadajte konečnú adresu servera.',
      status: status,
    ),
    _ => ServerException(
      json is Map && json['message'] is String && status < 500
          ? json['message'] as String
          : 'Firemný server odpovedal chybou $status.',
      denied: status == 403,
      status: status,
    ),
  };

  // ---- prihlásenie

  Future<ServerConnect> connect(String deviceName) async {
    final j = await call('POST', 'connect', body: {'device': deviceName});
    if (j
        case {
          'secret': final String secret,
          'code': final String code,
          'url': final String url,
        }
        when Uri.tryParse(url)?.path.startsWith('/pripojit/') ?? false) {
      // Otvorí sa adresa, ktorú zadal človek, nie ľubovoľná z odpovede.
      return ServerConnect(
        secret,
        code,
        '${base.replace(path: Uri.parse(url).path)}',
      );
    }
    throw const ServerException('Na tejto adrese neodpovedá firemný server.');
  }

  /// true = prihlásené, false = človek ešte nepotvrdil.
  Future<bool> finishConnect(ServerConnect connect) async {
    final (status, j) = await _call('POST', 'connect/token', null, const {}, {
      'secret': connect.secret,
    });
    if (status == 202) return false;
    token = (j as Map)['token'] as String;
    return true;
  }

  Future<ServerAccount> me() async => _account(await call('GET', 'me'));

  /// Požiada o pripojenie k firme. Prístup dá až jej správca.
  Future<ServerAccount> join(String key) async =>
      _account(await call('POST', 'companies/join', body: {'key': key}));

  Future<void> signOut() => call('DELETE', 'device');

  ServerAccount _account(Object? json) {
    try {
      return ServerAccount.fromJson(json as Map);
    } on TypeError {
      throw const ServerException('Na tejto adrese neodpovedá firemný server.');
    }
  }

  /// Oznamy o zmenách priamo zo servera (Server-Sent Events). Prvá udalosť
  /// (null) príde po pripojení. Skončí po splnení [until].
  Stream<Object?> watch(
    String path,
    String token, {
    required Future<void> until,
    Duration silence = const Duration(seconds: 100),
  }) async* {
    // Samotné zavretie klienta otvorenú odpoveď v prehliadači neukončí.
    final request =
        http.AbortableRequest('GET', base.resolve(path), abortTrigger: until)
          ..headers['Accept'] = 'text/event-stream'
          ..headers['Authorization'] = 'Bearer $token';
    const lost = ServerException('Spojenie s firemným serverom sa prerušilo.');
    final http.StreamedResponse r;
    try {
      r = await _http.send(request).timeout(timeout);
    } catch (_) {
      throw lost;
    }
    if (r.statusCode != 200) {
      // Nedočítaná odpoveď by držala spojenie.
      unawaited(r.stream.listen(null).cancel());
      throw lost;
    }
    yield null;
    try {
      // Server sa ozýva každých 40 sekúnd.
      await for (final line
          in r.stream
              .timeout(silence)
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (line.startsWith('data:')) yield jsonDecode(line.substring(5));
      }
    } catch (_) {
      throw lost;
    }
  }
}
