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

/// Prihlásenie k vlastnej databáze Firebase, alebo stav synchronizácie.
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
  bool busy = false;
  String? error;

  @override
  void dispose() {
    for (final c in [url, key, email, password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      password.clear();
    } on FirebaseException catch (e) {
      error = e.message;
    } on UserError catch (e) {
      error = e.message;
    } on PlatformException {
      error = 'Prihlásenie sa nepodarilo uložiť do úložiska Windows.';
    }
    if (mounted) setState(() => busy = false);
  }

  void _connect() => _run(
    () => app.connectDevices(
      url: url.text,
      key: key.text,
      email: email.text,
      password: password.text,
    ),
  );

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
                ? 'Neodoslaný čas a bežiaci časovač sú rovnaké na všetkých '
                      'zariadeniach s týmto prihlásením. Do Redmine sa čas '
                      'odosiela aj ďalej len ručne.'
                : 'Neodoslaný čas môže byť rovnaký na všetkých vašich '
                      'počítačoch. Údaje pôjdu cez vašu vlastnú databázu '
                      'Firebase. Ak používate jeden počítač, nechajte '
                      'polia prázdne, appka funguje aj bez nej.',
            style: _muted(context),
          ),
          if (problem != null) WarningBox(problem),
          if (on) ...[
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
            AppField(controller: email, label: 'E-mail'),
            _Explained(
              'Používateľ, ktorého ste si pridali vo Firebase, nie účet '
              'Google. Bez neho by váš čas videl každý, kto zistí adresu '
              'databázy. Heslo sa neukladá.',
              AppField(
                controller: password,
                label: 'Heslo',
                obscure: true,
                onSubmitted: (_) => busy ? null : _connect(),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                busy ? 'Prihlasujem…' : 'Prihlásiť a zapnúť',
                kind: Kind.primary,
                onPressed: busy ? null : _connect,
              ),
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

/// Návod pre človeka, ktorý Firebase nepozná. Názvy v úvodzovkách sú tak,
/// ako sú v anglickej konzole.
class SyncGuideCard extends StatelessWidget {
  const SyncGuideCard({super.key});

  static const _console = 'https://console.firebase.google.com/';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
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

class _CopyRules extends StatefulWidget {
  const _CopyRules();
  @override
  State<_CopyRules> createState() => _CopyRulesState();
}

class _CopyRulesState extends State<_CopyRules> {
  bool copied = false, shown = false;

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: databaseRules));
    if (!mounted) return;
    setState(() => copied = true);
    await Future<void>.delayed(const Duration(seconds: 3));
    if (mounted) setState(() => copied = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          AppButton(
            copied ? 'Skopírované' : 'Kopírovať pravidlá',
            icon: copied ? Icons.check_rounded : Icons.copy_rounded,
            height: 34,
            onPressed: _copy,
          ),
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
