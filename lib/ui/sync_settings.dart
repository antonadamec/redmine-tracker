import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../firebase/firebase_client.dart';
import '../firebase/rules.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart';
import 'theme.dart';
import 'widgets.dart';

TextStyle _muted(BuildContext context) =>
    TextStyle(fontSize: 14, color: context.c.muted);

/// Prihlásenie k vlastnej alebo firemnej databáze, alebo stav synchronizácie.
class SyncCard extends StatefulWidget {
  const SyncCard({super.key});
  @override
  State<SyncCard> createState() => _SyncCardState();
}

class _SyncCardState extends State<SyncCard> {
  late final AppController app = AppScope.read(context);
  late final url = TextEditingController(text: app.devicesUrl);
  late final key = TextEditingController(text: app.devicesKey);
  late final email = TextEditingController(text: app.devicesEmail);
  final password = TextEditingController();
  final invitation = TextEditingController();
  bool busy = false;
  String? error, info;

  @override
  void dispose() {
    for (final c in [url, key, email, password, invitation]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = info = null;
    });
    try {
      await action();
      password.clear();
    } on FirebaseException catch (e) {
      error = e.message;
    } on UserError catch (e) {
      error = e.message;
    } on PlatformException {
      error = 'Prihlásenie sa nepodarilo bezpečne uložiť.';
    }
    if (mounted) setState(() => busy = false);
  }

  bool get _invited => app.companyMode && !app.founding;

  void _connect() => _run(() async {
    if (_invited) await _takeInvitation();
    await app.connectDevices(
      url: _invited ? app.devicesUrl : url.text,
      key: _invited ? app.devicesKey : key.text,
      email: email.text,
      password: password.text,
    );
  });

  Future<void> _takeInvitation() async {
    if (app.devicesUrl.isNotEmpty) return;
    if (!await app.useInvitation(invitation.text)) {
      throw const UserError('Vložte celý odkaz, ktorý ste dostali od správcu.');
    }
  }

  void _forgotten() => _run(() async {
    await _takeInvitation();
    await app.sendPasswordReset(email.text);
    info =
        'Ak máte vo firme účet, príde vám e-mail s odkazom na nastavenie '
        'hesla.';
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final problem = error ?? app.devicesError;
    final on = app.devices != null;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text('Moje zariadenia', style: display(19)),
          Text(
            on
                ? 'Časovač, neodoslaný čas, neprítomnosti, pracovný fond '
                      'a nastavenia sú rovnaké na všetkých zariadeniach '
                      's týmto prihlásením, zmeny sa prenášajú hneď. Zvlášť '
                      'ostáva pripojenie na Redmine, skratka a správanie okna. '
                      'Do Redmine sa čas odosiela aj ďalej len ručne.'
                : 'Časovač, čas aj nastavenia môžu byť rovnaké na všetkých vašich '
                      'počítačoch aj na webe. ${app.desktop.isBrowser ? 'Prehliadač môže uložené údaje časom vymazať, preto '
                                'tu synchronizáciu odporúčame zapnúť.' : 'Ak používate jeden počítač, nechajte polia '
                                'prázdne, appka funguje aj bez nej.'}',
            style: _muted(context),
          ),
          if (!on)
            Segmented<bool>(
              expand: true,
              options: const {
                false: 'Súkromné použitie',
                true: 'Celofiremné použitie',
              },
              value: app.companyMode,
              onChanged: (v) {
                if (!busy) app.setCompanyMode(v);
              },
            ),
          if (!on)
            Text(
              !app.companyMode
                  ? 'Údaje pôjdu cez vašu vlastnú databázu Firebase.'
                  : app.founding
                  ? 'Pripojte databázu, ktorá bude spoločná pre celú firmu. '
                        'Kolegom potom pošlete odkaz a nič z tohto zadávať '
                        'nebudú.'
                  : 'Databázu nastavil správca vašej firmy, vy sa len '
                        'prihlásite.',
              style: _muted(context),
            ),
          if (problem != null) WarningBox(problem),
          if (info != null) Text(info!, style: semi.copyWith(color: c.primary)),
          if (on) ...[
            if (app.company case final company?) _Fact('Firma', company.name),
            _Fact('Prihlásenie', app.devicesEmail),
            _Fact('Databáza', app.devicesUrl.replaceFirst('https://', '')),
            _Fact(
              'Naposledy',
              app.devicesSyncedAt == null
                  ? 'zatiaľ nie'
                  : 'o ${clock(app.devicesSyncedAt!)}',
            ),
            Row(
              spacing: 8,
              children: [
                AppButton(
                  'Synchronizovať teraz',
                  icon: Icons.sync_rounded,
                  onPressed: busy ? null : () => _run(app.syncDevices),
                ),
                AppButton(
                  'Odhlásiť',
                  kind: Kind.ghost,
                  onPressed: busy ? null : () => _run(app.disconnectDevices),
                ),
              ],
            ),
            if (app.companyMode && app.companyChecked && app.company == null)
              _BecomeAdmin(busy: busy, check: () => _run(app.loadCompany)),
          ] else ...[
            if (_invited) ...[
              if (app.devicesUrl.isEmpty)
                AppField(
                  controller: invitation,
                  label: 'Odkaz od správcu',
                  hint: 'https://…#firma=…',
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _Fact(
                        'Databáza',
                        app.devicesUrl.replaceFirst('https://', ''),
                      ),
                    ),
                    AppButton(
                      'Zmeniť',
                      kind: Kind.ghost,
                      height: 34,
                      onPressed: busy ? null : app.forgetInvitation,
                    ),
                  ],
                ),
            ] else ...[
              AppField(
                controller: url,
                label: 'Adresa databázy',
                hint: 'https://názov.europe-west1.firebasedatabase.app',
              ),
              _Explained(
                'Povie Firebase, do ktorého projektu sa prihlasujete. Nájdete ho '
                'v nastaveniach projektu. Kľúč z Redmine sem nepatrí, do databázy '
                'sa neposiela.',
                AppField(controller: key, label: 'Web API kľúč'),
              ),
            ],
            AppField(controller: email, label: 'E-mail'),
            _Explained(
              _invited
                  ? 'Heslo ste si nastavili cez odkaz v e-maile po pridaní '
                        'do firmy. Appka ho neukladá.'
                  : 'Používateľ, ktorého ste si pridali vo Firebase, nie účet '
                        'Google. Bez neho by váš čas videl každý, kto zistí '
                        'adresu databázy. Heslo sa neukladá.',
              AppField(
                controller: password,
                label: 'Heslo',
                obscure: true,
                onSubmitted: (_) => busy ? null : _connect(),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  busy ? 'Prihlasujem…' : 'Prihlásiť a zapnúť',
                  kind: Kind.primary,
                  onPressed: busy ? null : _connect,
                ),
                if (_invited)
                  AppButton(
                    'Nové heslo e-mailom',
                    kind: Kind.ghost,
                    onPressed: busy ? null : _forgotten,
                  ),
                if (app.companyMode)
                  AppButton(
                    app.founding
                        ? 'Mám odkaz od správcu'
                        : 'Zakladám firemnú databázu',
                    kind: Kind.ghost,
                    onPressed: busy
                        ? null
                        : () => app.setFounding(!app.founding),
                  ),
              ],
            ),
          ],
          if (busy) LinearProgressIndicator(color: c.primary, minHeight: 2),
        ],
      ),
    );
  }
}

class _Explained extends StatelessWidget {
  const _Explained(this.text, this.field);
  final String text;
  final Widget field;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      field,
      Text(text, style: _muted(context).copyWith(fontSize: 13)),
    ],
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 110, child: Text(label, style: _muted(context))),
      Expanded(
        child: Text(
          value,
          style: semi,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// Zostáva urobiť z prihláseného používateľa správcu. V appke to nejde
/// naschvál, inak by sa ním mohol stať ktokoľvek.
class _BecomeAdmin extends StatelessWidget {
  const _BecomeAdmin({required this.busy, required this.check});
  final bool busy;
  final VoidCallback check;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final uid = app.companyAdmin?.uid ?? '';
    if (app.isAdmin) {
      return Text(
        app.desktop.isBrowser
            ? 'Ste správca. Firmu dokončíte v záložke „Správa firmy“.'
            : 'Ste správca. Firmu dokončíte vo webovej verzii, v Nastaveniach '
                  'na záložke „Správa firmy“.',
        style: semi,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text('Ešte sa urobte správcom', style: semi.copyWith(fontSize: 15)),
        SelectableText(
          'V konzole Firebase otvorte „Realtime Database“, záložku „Data“. '
          'Pri najvyššom riadku kliknite na plus a pridajte kľúč „admins“, '
          'pod neho ďalším plusom kľúč s vaším ID (nižšie) a hodnotou true '
          'typu boolean.',
          style: _muted(context),
        ),
        SelectableText(uid, style: semi),
        Row(
          spacing: 8,
          children: [
            CopyButton('Kopírovať moje ID', uid),
            AppButton('Overiť', height: 34, onPressed: busy ? null : check),
          ],
        ),
      ],
    );
  }
}

class _CompanyInfoCard extends StatelessWidget {
  const _CompanyInfoCard();
  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text('Ako to funguje vo firme', style: display(19)),
        for (final text in const [
          'Správca vás pridá a pošle vám odkaz na appku. Z Firebase vám príde '
              'e-mail, cez ktorý si nastavíte heslo.',
          'Po otvorení odkazu sa tu len prihlásite. V appke pre Windows odkaz '
              'vložíte raz do poľa „Odkaz od správcu“.',
          'Appka váš čas ukazuje len vám, kolegom ani správcovi nie. Kto má '
              'prístup do konzoly Firebase, sa však k údajom v databáze '
              'dostane.',
          'API kľúč z Redmine sa do databázy neposiela, zadáva si ho každý '
              'sám.',
        ])
          Text(text, style: _muted(context)),
      ],
    ),
  );
}

/// Návod pre človeka, ktorý Firebase nepozná. Názvy v úvodzovkách sú tak,
/// ako sú v anglickej konzole.
class SyncGuideCard extends StatelessWidget {
  const SyncGuideCard({super.key});

  static const _console = 'https://console.firebase.google.com/';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.companyMode && !app.founding && app.devices == null ||
        app.company != null) {
      return const _CompanyInfoCard();
    }
    final steps = <(String, String, Widget?)>[
      (
        'Vytvorte projekt',
        'Prihláste sa účtom Google a zvoľte „Create a project“. Názov je '
            'ľubovoľný, Google Analytics netreba.',
        AppButton(
          'Otvoriť Firebase',
          icon: Icons.open_in_new_rounded,
          height: 34,
          onPressed: () => app.desktop.openUrl(_console),
        ),
      ),
      (
        'Vytvorte databázu',
        'V ponuke „Databases & Storage“ otvorte „Realtime Database“ '
            'a kliknite na „Create database“. Ako miesto vyberte Belgicko '
            '(europe-west1) a potom „Locked mode“.',
        null,
      ),
      (
        'Vložte pravidlá',
        'V databáze otvorte záložku „Rules“, celý text nahraďte týmito '
            'pravidlami a kliknite na „Publish“. Vďaka nim vidí každý len '
            'svoj čas.',
        const _CopyRules(),
      ),
      (
        'Zapnite prihlásenie',
        'V ponuke „Security“ otvorte „Authentication“, v záložke '
            '„Sign-in method“ zapnite „Email/Password“ a uložte.',
        null,
      ),
      (
        'Pridajte seba',
        'Tam isto v záložke „Users“ kliknite na „Add user“ a zadajte e-mail '
            'a nové heslo len pre túto appku, nie heslo k účtu Google. Rolu '
            'netreba. „Users and permissions“ v nastaveniach projektu je '
            'niečo iné, tam nič nepridávajte.',
        null,
      ),
      (
        'Získajte Web API kľúč',
        'V nastaveniach projektu („Settings“, „General“) kliknite dole '
            'v časti „Your apps“ na ikonu webu „</>“. Zadajte ľubovoľný názov '
            'a potvrďte „Register app“. Kľúč je v zobrazenom kóde pri '
            '„apiKey“, bez úvodzoviek. Nič sa neinštaluje.',
        null,
      ),
      (
        'Opíšte údaje sem',
        'Adresa databázy je v „Realtime Database“, záložka „Data“, hore nad '
            'údajmi. Pridajte kľúč, e-mail a heslo z predošlých krokov.',
        null,
      ),
    ];
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ako si pripraviť databázu', style: display(19)),
          const SizedBox(height: 6),
          Text(
            'Robí sa to len raz. Na ďalšom počítači už '
            'stačí zadať tie isté údaje.',
            style: _muted(context),
          ),
          for (final (i, (title, text, action)) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${i + 1}.',
                      style: bold.copyWith(
                        fontSize: 15,
                        color: context.c.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(title, style: semi.copyWith(fontSize: 15)),
                        SelectableText(text, style: _muted(context)),
                        if (action != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: action,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Skopíruje text a na chvíľu to potvrdí.
class CopyButton extends StatefulWidget {
  const CopyButton(this.label, this.text, {super.key});
  final String label, text;
  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => copied = true);
    await Future<void>.delayed(const Duration(seconds: 3));
    if (mounted) setState(() => copied = false);
  }

  @override
  Widget build(BuildContext context) => AppButton(
    copied ? 'Skopírované' : widget.label,
    icon: copied ? Icons.check_rounded : Icons.copy_rounded,
    height: 34,
    onPressed: _copy,
  );
}

class _CopyRules extends StatefulWidget {
  const _CopyRules();
  @override
  State<_CopyRules> createState() => _CopyRulesState();
}

class _CopyRulesState extends State<_CopyRules> {
  bool shown = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const CopyButton('Kopírovať pravidlá', databaseRules),
          AppButton(
            shown ? 'Skryť' : 'Zobraziť',
            kind: Kind.ghost,
            height: 34,
            onPressed: () => setState(() => shown = !shown),
          ),
        ],
      ),
      if (shown)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.c.soft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectableText(
            databaseRules.trim(),
            style: const TextStyle(fontFamily: 'Consolas', fontSize: 12),
          ),
        ),
    ],
  );
}
