import 'dart:typed_data';

import '../services/timer_service.dart';

enum Secret {
  redmineKey('redmine_api_key'),

  /// Prihlásenie do Firebase. Heslo sa neukladá nikde.
  firebaseToken('firebase_refresh_token'),

  /// Prihlásenie appky na firemný server.
  serverToken('server_token');

  const Secret(this.storageKey);
  final String storageKey;
}

/// To, čo appka potrebuje od systému. V testoch sa nahrádza.
abstract class Desktop {
  /// Webová verzia: bez lišty, skratky, automatického spustenia a sledovania
  /// nečinnosti.
  bool get isBrowser;

  /// Adresa webovej verzie, null mimo prehliadača.
  Uri? get webAddress;

  /// Firemný server, z ktorého sa web otvoril. null = samostatná appka.
  Uri? get server;

  /// Hlavičky pre volania servera s prihlásením z prehliadača.
  Map<String, String> get sessionHeaders;

  /// Prejde v tejto karte na inú stránku servera. Mimo webu nerobí nič.
  void leave(String path);

  /// Firemný odkaz, s ktorým sa appka otvorila.
  String? get invitation;

  /// Prečo sa Redmine nedá zavolať, ak to systém vie zistiť presnejšie.
  Future<String?> explainUnreachable(Uri redmine);

  DateTime lastInput(DateTime now);

  /// Tajomstvá patria do zabezpečeného úložiska, nie do databázy.
  Future<String?> readSecret(Secret secret);
  Future<void> writeSecret(Secret secret, String? value);

  /// Zaregistruje globálnu skratku. Vráti false, ak je obsadená.
  bool setHotkey(String? accelerator, void Function() onPressed);
  bool setAutostart(bool enabled);

  void onSession(void Function(SessionEvent) listener);
  void showWindow();
  void quit();
  void openUrl(String url);

  /// Na Windows sa spýta, kam súbor uložiť, v prehliadači ho stiahne. Vráti
  /// názov uloženého súboru, null = používateľ to zrušil.
  Future<String?> saveFile(String name, String mimeType, Uint8List bytes);

  /// Názov tohto počítača, uvidia ho ostatné moje zariadenia.
  String get deviceName;
  void updateTray(TrayState state);
}

class TrayState {
  const TrayState({
    required this.tooltip,
    required this.running,
    required this.title,
    required this.toggleLabel,
    required this.canToggle,
    required this.recent,
  });
  final String tooltip, title, toggleLabel;
  final bool running, canToggle;

  /// Úlohy, na ktoré sa dá rovno prepnúť: (ID, popis).
  final List<(int, String)> recent;

  /// Čo je vidno v ponuke. Čas sa mení len v bubline, ponuka sa neprestavuje.
  String get menuKey => '$running|$title|$toggleLabel|$canToggle|$recent';
}

class TrayActions {
  const TrayActions({
    required this.toggle,
    required this.startIssue,
    required this.open,
    required this.quit,
  });
  final void Function() toggle, open, quit;
  final void Function(int issueId) startIssue;
}
