import '../firebase/firebase_client.dart';
import 'entry_service.dart' show UserError;

/// Nastavenia, ktoré správca určil pre celú firmu.
class CompanyConfig {
  const CompanyConfig({required this.name, this.redmineUrl = ''});

  static CompanyConfig? parse(Object? json) => json is! Map
      ? null
      : CompanyConfig(
          name: json['name'] is String ? json['name'] as String : '',
          redmineUrl: json['redmineUrl'] is String
              ? json['redmineUrl'] as String
              : '',
        );

  final String name, redmineUrl;

  Map<String, Object?> toJson() => {'name': name, 'redmineUrl': redmineUrl};
}

class Member {
  const Member({
    required this.uid,
    required this.email,
    required this.active,
    required this.admin,
  });
  final String uid, email;
  final bool active, admin;
}

/// Firemná časť databázy. Čo kto smie, strážia pravidlá databázy, nie appka.
class Company {
  Company(this._client);
  final FirebaseClient _client;

  String get uid => _client.uid ?? '';

  Future<bool> isAdmin() async => await _client.get('admins/$uid') == true;

  /// null = databáza je súkromná.
  Future<CompanyConfig?> config() async =>
      CompanyConfig.parse(await _client.get('company/config'));

  Future<void> save(CompanyConfig config, {required String email}) async {
    if (config.name.trim().isEmpty) {
      throw const UserError('Zadajte názov firmy.');
    }
    // Správca patrí do zoznamu tiež, nech je úplný.
    await _client.patch('members/$uid', {'email': email, 'active': true});
    await _client.patch('company', {'config': config.toJson()});
  }

  Future<List<Member>> members() async {
    final admins = await _client.get('admins');
    final members = await _client.get('members');
    return [
      if (members is Map)
        for (final MapEntry(:key, :value) in members.entries)
          if (value is Map)
            Member(
              uid: '$key',
              email: value['email'] is String ? value['email'] as String : '',
              active: value['active'] == true,
              admin: admins is Map && admins[key] == true,
            ),
    ]..sort((a, b) => a.email.compareTo(b.email));
  }

  /// Založí účet, pridá ho medzi členov a dá poslať e-mail na nastavenie
  /// hesla. S [existingUid] sa pridá účet, ktorý už vo Firebase je.
  Future<void> addMember(String email, {String existingUid = ''}) async {
    final mail = email.trim().toLowerCase();
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(mail)) {
      throw const UserError('Zadajte platný e-mail.');
    }
    final known = existingUid.trim();
    if (known.contains(RegExp(r'[/.#$\[\]\s]'))) {
      throw const UserError('ID používateľa nie je platné.');
    }
    final id = known.isEmpty ? await _client.createUser(mail) : known;
    await _client.patch('members/$id', {'email': mail, 'active': true});
    if (known.isEmpty) await _client.sendPasswordReset(mail);
  }

  Future<void> setActive(Member m, bool active) async {
    // Bez prístupu nesmie ostať ani správcom.
    if (!active && m.admin) await setAdmin(m, false);
    await _client.patch('members/${m.uid}', {'active': active});
  }

  Future<void> setAdmin(Member m, bool admin) =>
      _client.patch('admins', {m.uid: admin ? true : null});

  Future<void> resetPassword(Member m) => _client.sendPasswordReset(m.email);
}
