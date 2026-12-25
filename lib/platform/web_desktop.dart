import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:web/web.dart' as web;

import '../services/timer_service.dart';
import 'desktop.dart';

/// Appka v prehliadači.
class WebDesktop implements Desktop {
  WebDesktop._(this.invitation, {this.server});

  final _storage = const FlutterSecureStorage();

  /// Zámok drží prehliadač, kým je karta otvorená. false = appka beží inde.
  static Future<bool> claimSingleTab() {
    final result = Completer<bool>();
    web.window.navigator.locks.request(
      'redmine_tracker',
      web.LockOptions(ifAvailable: true),
      (web.Lock? lock) {
        result.complete(lock != null);
        return (lock == null ? Future<void>.value() : Completer<void>().future)
            .toJS;
      }.toJS,
    );
    return result.future;
  }

  static Future<WebDesktop> load() async {
    // Bez tohto môže prehliadač pri nedostatku miesta údaje zahodiť.
    unawaited(web.window.navigator.storage.persist().toDart);
    // Stránku trackera vracia firemný server a pridá do nej svoju adresu.
    final home = web.document
        .querySelector('meta[name="tracker-server"]')
        ?.getAttribute('content');
    if (home != null) {
      return WebDesktop._(
        null,
        server: Uri.parse(web.window.location.href).resolve(home),
      );
    }
    final hash = web.window.location.hash;
    if (hash.contains('firma=')) {
      web.window.history.replaceState(null, '', _here.toString());
      return WebDesktop._(hash);
    }
    return WebDesktop._(await _companyFile());
  }

  static Uri get _here => Uri.base.removeFragment();

  /// Firma s vlastným webom môže vedľa appky uložiť súbor `firma.txt`
  /// s odkazom pre používateľov, potom ho nemusí nikto ani otvárať.
  static Future<String?> _companyFile() async {
    try {
      final r = await web.window
          .fetch('firma.txt'.toJS, web.RequestInit(cache: 'no-cache'))
          .toDart
          .timeout(const Duration(seconds: 5));
      return r.ok ? (await r.text().toDart).toDart : null;
    } catch (_) {
      return null;
    }
  }

  @override
  final Uri? server;

  /// Laravel dá token proti cudzím stránkam do cookie, ktorú cudzia stránka
  /// neprečíta.
  @override
  Map<String, String> get sessionHeaders {
    for (final cookie in web.document.cookie.split('; ')) {
      if (cookie.startsWith('XSRF-TOKEN=')) {
        return {'X-XSRF-TOKEN': Uri.decodeComponent(cookie.substring(11))};
      }
    }
    return const {};
  }

  @override
  void leave(String path) => web.window.location.assign(path);

  @override
  final String? invitation;

  @override
  bool get isBrowser => true;

  @override
  Uri get webAddress => _here;

  /// Prehliadač chybu CORS od nedostupného servera neodlíši. Požiadavka bez
  /// kľúča a bez nároku na odpoveď prejde len vtedy, keď server beží.
  @override
  Future<String?> explainUnreachable(Uri redmine) async {
    final page = web.window.location;
    if (page.protocol == 'https:' && redmine.scheme == 'http') {
      return 'Web na zabezpečenej adrese sa na Redmine cez http nepripojí. '
          'Redmine musí mať adresu https.';
    }
    try {
      await web.window
          .fetch(
            '$redmine'.toJS,
            web.RequestInit(
              mode: 'no-cors',
              credentials: 'omit',
              cache: 'no-store',
            ),
          )
          .toDart
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return null;
    }
    return 'Redmine beží, ale nepovoľuje volania z webu. Jeho správca musí '
        'povoliť adresu ${page.origin} (CORS). Appka pre Windows funguje aj '
        'bez toho.';
  }

  /// Čo sa deje mimo tejto karty, prehliadač nepovie.
  @override
  DateTime lastInput(DateTime now) => now;

  @override
  void onSession(void Function(SessionEvent) listener) {}

  @override
  Future<String?> readSecret(Secret secret) =>
      _storage.read(key: secret.storageKey);

  @override
  Future<void> writeSecret(Secret secret, String? value) => value == null
      ? _storage.delete(key: secret.storageKey)
      : _storage.write(key: secret.storageKey, value: value);

  @override
  bool setHotkey(String? accelerator, void Function() onPressed) => true;

  @override
  bool setAutostart(bool enabled) => true;

  @override
  void showWindow() {}

  @override
  void quit() {}

  @override
  void openUrl(String url) => web.window.open(url, '_blank', 'noopener');

  @override
  Future<String?> saveFile(
    String name,
    String mimeType,
    Uint8List bytes,
  ) async {
    final url = web.URL.createObjectURL(
      web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType)),
    );
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body!.append(link);
    link
      ..click()
      ..remove();
    // Prehliadač si obsah berie až po kliknutí, adresa musí chvíľu platiť.
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    return name;
  }

  @override
  String get deviceName {
    final agent = web.window.navigator.userAgent;
    final browser = agent.contains('Edg/')
        ? 'Edge'
        : agent.contains('Firefox/')
        ? 'Firefox'
        : agent.contains('Chrome/')
        ? 'Chrome'
        : agent.contains('Safari/')
        ? 'Safari'
        : 'prehliadač';
    return 'web ($browser)';
  }

  @override
  void updateTray(TrayState state) => web.document.title = state.running
      ? '${state.tooltip} · Redmine Tracker'
      : 'Redmine Tracker';
}
