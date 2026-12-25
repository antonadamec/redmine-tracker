import 'dart:convert';

import 'firebase_client.dart';

/// Prístup k firemnej databáze v jednom odkaze, aby ho nikto nemusel
/// opisovať. Nie je tajný: bez účtu, ktorý pridal správca, je nanič.
class Invitation {
  const Invitation(this.databaseUrl, this.apiKey);
  final String databaseUrl, apiKey;

  static const _name = 'firma';

  String get code => base64Url
      .encode(utf8.encode(jsonEncode({'d': databaseUrl, 'k': apiKey})))
      .replaceAll('=', '');

  String link(Uri web) => '${web.removeFragment()}#$_name=$code';

  /// Prečíta celý odkaz aj samotný kód. null, ak to nie je pozvánka.
  static Invitation? parse(String text) {
    final code = text.trim().split('#').last.replaceFirst('$_name=', '');
    try {
      final j = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(code))),
      );
      if (j case {'d': final String url, 'k': final String key}
          when key.isNotEmpty) {
        return Invitation('${FirebaseClient.parseDatabaseUrl(url)}', key);
      }
    } on FormatException {
      // Nie je to kód.
    } on FirebaseException {
      // Adresa nepatrí Firebase.
    }
    return null;
  }
}
