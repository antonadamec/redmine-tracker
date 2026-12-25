import 'package:material_ui/material_ui.dart';

import '../firebase/firebase_client.dart';
import '../firebase/invitation.dart';
import '../redmine/redmine_client.dart';
import '../services/app_controller.dart';
import '../services/company.dart';
import '../services/entry_service.dart';
import 'sync_settings.dart';
import 'theme.dart';
import 'widgets.dart';

TextStyle _muted(BuildContext context) =>
    TextStyle(fontSize: 14, color: context.c.muted);

/// Spustí úpravu firemnej databázy a zapamätá si prípadnú chybu.
mixin _Work<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error, info;
  String code = '';

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = info = null;
      code = '';
    });
    try {
      await action();
    } on FirebaseException catch (e) {
      error = e.message;
      code = e.code;
    } on RedmineException catch (e) {
      error = e.message;
    } on UserError catch (e) {
      error = e.message;
    }
    if (mounted) setState(() => busy = false);
  }

  List<Widget> get outcome => [
    if (error != null) WarningBox(error!),
    if (info != null)
      Text(info!, style: semi.copyWith(color: context.c.primary)),
    if (busy) LinearProgressIndicator(color: context.c.primary, minHeight: 2),
  ];
}

class _AdminCard extends StatelessWidget {
  const _AdminCard(this.title, this.text, this.children);
  final String title, text;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(title, style: display(19)),
        Text(text, style: _muted(context)),
        ...children,
      ],
    ),
  );
}

/// Zapnutie firemného režimu a spoločné nastavenia.
class CompanyCard extends StatefulWidget {
  const CompanyCard({super.key});
  @override
  State<CompanyCard> createState() => _CompanyCardState();
}

class _CompanyCardState extends State<CompanyCard> with _Work {
  late final AppController app = AppScope.read(context);
  late final name = TextEditingController(text: app.company?.name);
  late final redmine = TextEditingController(
    text: app.company?.redmineUrl ?? app.settings.url,
  );

  @override
  void dispose() {
    name.dispose();
    redmine.dispose();
    super.dispose();
  }

  void _save() => run(() async {
    final url = redmine.text.trim();
    await app.companyAdmin!.save(
      CompanyConfig(
        name: name.text.trim(),
        redmineUrl: url.isEmpty ? '' : '${RedmineClient.normalizeUrl(url)}',
      ),
      email: app.devicesEmail,
    );
    await app.loadCompany();
    info = 'Uložené.';
  });

  @override
  Widget build(BuildContext context) {
    final on = AppScope.of(context).company != null;
    return _AdminCard(
      'Firma',
      on
          ? 'Databáza je celofiremná. Prístup majú len používatelia zo '
                'zoznamu vedľa.'
          : 'Uložením sa z databázy stane celofiremná. Odvtedy sa do nej '
                'dostanú len používatelia, ktorých pridáte.',
      [
        AppField(controller: name, label: 'Názov firmy'),
        AppField(
          controller: redmine,
          label: 'Adresa Redmine',
          hint: 'https://redmine.priklad.sk',
        ),
        Text(
          'Adresa sa novým používateľom predvyplní. API kľúč si každý zadá '
          'sám, do databázy sa neposiela.',
          style: _muted(context).copyWith(fontSize: 13),
        ),
        ...outcome,
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            on ? 'Uložiť' : 'Zapnúť celofiremné použitie',
            kind: Kind.primary,
            onPressed: busy ? null : _save,
          ),
        ),
      ],
    );
  }
}

class InvitationCard extends StatelessWidget {
  const InvitationCard({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final web = app.desktop.webAddress;
    if (app.company == null || web == null) return const SizedBox();
    final link = Invitation(app.devicesUrl, app.devicesKey).link(web);
    return _AdminCard(
      'Odkaz pre používateľov',
      'Pošlite ho kolegom. Na webe ho stačí otvoriť, v appke pre Windows sa '
          'vloží do Nastavení. Databázu už nenastavujú. Odkaz sám prístup '
          'nedáva, treba aj účet zo zoznamu.',
      [
        SelectableText(link, style: const TextStyle(fontSize: 13)),
        Align(
          alignment: Alignment.centerLeft,
          child: CopyButton('Kopírovať odkaz', link),
        ),
      ],
    );
  }
}

class MembersCard extends StatefulWidget {
  const MembersCard({super.key});
  @override
  State<MembersCard> createState() => _MembersCardState();
}

class _MembersCardState extends State<MembersCard> with _Work {
  late final AppController app = AppScope.read(context);
  final email = TextEditingController(), uid = TextEditingController();
  List<Member>? members;
  bool existing = false, _loaded = false;

  @override
  void dispose() {
    email.dispose();
    uid.dispose();
    super.dispose();
  }

  Company get _company => app.companyAdmin!;

  Future<void> _reload() async {
    final next = await _company.members();
    if (mounted) setState(() => members = next);
  }

  void _add() => run(() async {
    final mail = email.text.trim();
    final id = existing ? uid.text : '';
    if (existing && id.trim().isEmpty) {
      throw const UserError('Doplňte ID používateľa.');
    }
    try {
      await _company.addMember(mail, existingUid: id);
    } on FirebaseException catch (e) {
      if (e.code == 'EMAIL_EXISTS') existing = true;
      rethrow;
    }
    email.clear();
    uid.clear();
    existing = false;
    info = id.isEmpty
        ? '$mail je pridaný. E-mail na nastavenie hesla je odoslaný, ešte mu '
              'pošlite odkaz.'
        : '$mail je pridaný, prihlási sa svojím doterajším heslom.';
    await _reload();
  });

  void _change(Future<void> Function(Company c) action, [String? done]) =>
      run(() async {
        await action(_company);
        await _reload();
        info = done;
      });

  @override
  Widget build(BuildContext context) {
    if (AppScope.of(context).company == null) return const SizedBox();
    if (!_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run(_reload);
      });
    }
    return _AdminCard(
      'Používatelia',
      'Pridaním vznikne účet a Firebase pošle na zadanú adresu e-mail na '
          'nastavenie hesla. Čas kolegov appka neukazuje ani správcovi.',
      [
        AppField(
          controller: email,
          label: 'E-mail nového používateľa',
          onSubmitted: (_) => busy ? null : _add(),
        ),
        if (existing) ...[
          AppField(controller: uid, label: 'ID používateľa (User UID)'),
          Text(
            'Účet už existuje, treba ho len priradiť. ID nájdete vo Firebase '
            'v časti „Authentication“, záložka „Users“.',
            style: _muted(context).copyWith(fontSize: 13),
          ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            'Pridať používateľa',
            kind: Kind.primary,
            onPressed: busy ? null : _add,
          ),
        ),
        ...outcome,
        for (final m in members ?? const <Member>[]) _row(m),
      ],
    );
  }

  Widget _row(Member m) {
    final me = m.uid == _company.uid;
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(m.email, style: semi.copyWith(fontSize: 15)),
          Text(
            [
              if (me) 'vy',
              if (!m.active) 'bez prístupu' else if (m.admin) 'správca',
              if (m.active && !m.admin) 'používateľ',
            ].join(', '),
            style: _muted(context),
          ),
          if (!me)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (m.active) ...[
                  _action(
                    m.admin ? 'Odobrať správcu' : 'Urobiť správcom',
                    () => _change((c) => c.setAdmin(m, !m.admin)),
                  ),
                  _action(
                    'Poslať nové heslo',
                    () => _change(
                      (c) => c.resetPassword(m),
                      'E-mail na nastavenie hesla pre ${m.email} je odoslaný.',
                    ),
                  ),
                  _action(
                    'Odobrať prístup',
                    () => _change((c) => c.setActive(m, false)),
                  ),
                ] else
                  _action(
                    'Vrátiť prístup',
                    () => _change((c) => c.setActive(m, true)),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _action(String label, VoidCallback onPressed) =>
      AppButton(label, height: 32, onPressed: busy ? null : onPressed);
}
