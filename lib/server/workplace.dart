import 'server_client.dart';

/// Firma na serveri, v ktorej sa práve pracuje.
class Workplace {
  Workplace({
    required this.server,
    required this.userId,
    required this.company,
    this.onAccessLost,
  });
  final ServerClient server;
  final int userId;
  ServerCompany company;

  /// Server odmietol prístup: skončilo prihlásenie alebo členstvo vo firme.
  final void Function()? onAccessLost;
}
