import '../services/timer_service.dart';

/// To, čo appka potrebuje od systému. V testoch sa nahrádza.
abstract class Desktop {
  DateTime lastInput(DateTime now);

  Future<String?> readApiKey();
  Future<void> writeApiKey(String? key);

  /// Zaregistruje globálnu skratku. Vráti false, ak je obsadená.
  bool setHotkey(String? accelerator, void Function() onPressed);
  bool setAutostart(bool enabled);

  void onSession(void Function(SessionEvent) listener);
  void showWindow();
  void quit();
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
