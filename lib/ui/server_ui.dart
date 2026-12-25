import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../redmine/redmine_client.dart';
import '../server/server_client.dart';
import '../server/workspaces.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart';
import '../services/sync_store.dart';
import 'theme.dart';
import 'widgets.dart';

class WorkspacesScope extends InheritedNotifier<Workspaces> {
  const WorkspacesScope({
    super.key,
    required Workspaces workspaces,
    required super.child,
  }) : super(notifier: workspaces);

  static Workspaces? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkspacesScope>()?.notifier;
  static Workspaces read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<WorkspacesScope>()!.notifier!;
}

TextStyle _muted(BuildContext context) =>
    TextStyle(fontSize: 14, color: context.c.muted);

/// Prepne firmu. Bežiaci časovač by v inej firme nebolo vidno, preto sa
/// najprv zastaví.
Future<void> openWorkspace(BuildContext context, int? id) async {
  final app = AppScope.read(context),
      workspaces = WorkspacesScope.read(context);
  if (id == workspaces.companyId) return;
  if (app.timer.running != null) {
    final stop = await openDialog<bool>(
      context,
      Builder(
        builder: (context) => AppDialog(
          title: 'Časovač ešte beží',
          width: 480,
          actions: [
            dialogButton(
              'Zastaviť a prepnúť',
              kind: Kind.primary,
              onPressed: () => Navigator.pop(context, true),
            ),
            dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
          ],
          children: const [
            Text(
              'Každá firma má vlastný časovač. Pred prepnutím sa tento zastaví '
              'a čas sa uloží.',
            ),
          ],
        ),
      ),
    );
    if (stop != true || !context.mounted) return;
    await app.stop();
    if (!context.mounted) return;
  }
  await guard(context, () => workspaces.open(id));
}

/// Názov firmy v hornej lište, po kliknutí ponuka na prepnutie.
class WorkspaceSwitch extends StatelessWidget {
  const WorkspaceSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final workspaces = WorkspacesScope.of(context);
    if (workspaces == null || workspaces.account == null) {
      return const SizedBox.shrink();
    }
    final c = context.c;
    final current = workspaces.companyId;
    final options = [
      for (final company in workspaces.active) (company.id, company.name),
      // 0 = súkromné, null by ponuka brala ako zrušenie.
      if (!workspaces.onServer) (0, 'Súkromné'),
    ];
    final name = options.firstWhere((o) => o.$1 == (current ?? 0)).$2;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: semi.copyWith(fontSize: 14, color: c.primary),
          ),
        ),
        if (options.length > 1)
          Icon(Icons.expand_more_rounded, size: 18, color: c.primary),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: options.length == 1
          ? label
          : PopupMenuButton<int>(
              tooltip: 'Prepnúť firmu',
              position: PopupMenuPosition.under,
              borderRadius: BorderRadius.circular(8),
              onSelected: (id) => openWorkspace(context, id == 0 ? null : id),
              itemBuilder: (_) => [
                for (final (id, name) in options)
                  CheckedPopupMenuItem(
                    value: id,
                    checked: id == (current ?? 0),
                    child: Text(name),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: label,
              ),
            ),
    );
  }
}

/// Prihlásenie na server skončilo, čas sa zatiaľ ukladá len v zariadení.
class SignedOutBox extends StatelessWidget {
  const SignedOutBox({super.key, required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final workspaces = WorkspacesScope.of(context);
    if (workspaces == null || !workspaces.signedOut) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: WarningBox(
        'Prihlásenie na firemný server skončilo. Čas sa ďalej ukladá v tomto '
        'počítači a po prihlásení sa pošle.',
        action: AppButton('Prihlásiť sa', height: 34, onPressed: onSignIn),
      ),
    );
  }
}

/// Zadanie API kľúča, keď Redmine určila firma.
class RedmineKeyForm extends StatefulWidget {
  const RedmineKeyForm({super.key, this.onDone, this.later});
  final VoidCallback? onDone, later;
  @override
  State<RedmineKeyForm> createState() => _RedmineKeyFormState();
}

class _RedmineKeyFormState extends State<RedmineKeyForm> {
  late final AppController app = AppScope.read(context);
  final key = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await app.connectCompany(key.text);
      key.clear();
      widget.onDone?.call();
    } on UserError catch (e) {
      error = e.message;
    } on RedmineException catch (e) {
      error = e.message;
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      AppField(
        controller: key,
        label: 'API kľúč',
        obscure: true,
        error: error,
        hint: app.hasApiKey ? 'Uložený. Sem napíšte len nový.' : null,
        onSubmitted: (_) => _save(),
      ),
      Text(
        'Nájdete ho v Redmine v časti Môj účet. Uloží sa zašifrovaný na '
        'firemnom serveri a platí pre všetky vaše zariadenia.',
        style: _muted(context),
      ),
      Row(
        spacing: 8,
        children: [
          AppButton(
            busy ? 'Overujem…' : 'Uložiť kľúč',
            kind: Kind.primary,
            onPressed: busy ? null : _save,
          ),
          AppButton(
            'Otvoriť Môj účet',
            onPressed: () => app.desktop.openUrl(
              '${app.settings.url.replaceFirst(RegExp(r'/+$'), '')}/my/account',
            ),
          ),
          if (widget.later != null)
            AppButton('Neskôr', kind: Kind.ghost, onPressed: widget.later),
        ],
      ),
    ],
  );
}

/// Výzva po prihlásení do firmy.
class RedmineKeyDialog extends StatelessWidget {
  const RedmineKeyDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    void close() => Navigator.pop(context);
    return AppDialog(
      title: 'Pripojte sa na Redmine',
      width: 540,
      children: [
        Text(
          'Firma ${app.workplace!.company.name} používa Redmine na adrese '
          '${app.settings.url}. Kým nezadáte svoj API kľúč, čas sa dá merať, '
          'ale úlohy sa nenačítajú a nič sa nedá odoslať.',
        ),
        RedmineKeyForm(onDone: close, later: close),
      ],
    );
  }
}

/// Pripojenie na Redmine vo firme. Adresu určuje jej správca.
class CompanyRedmine extends StatelessWidget {
  const CompanyRedmine({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final url = app.settings.url;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (url.isEmpty)
          Text(
            app.workplace!.company.admin
                ? 'Firma ešte nemá adresu Redmine. Doplňte ju v administrácii.'
                : 'Správca firmy ešte nenastavil adresu Redmine. Čas sa dá '
                      'merať už teraz.',
            style: _muted(context),
          )
        else ...[
          _Fact('Redmine', url),
          _Fact(
            'Pripojenie',
            app.me != null
                ? 'ako ${app.me!.name}'
                : app.hasApiKey
                ? 'kľúč je uložený'
                : 'chýba API kľúč',
          ),
          const RedmineKeyForm(),
        ],
      ],
    );
  }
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

/// Prihlásenie na firemný server, firmy a pripojenie do ďalšej.
class ServerCard extends StatefulWidget {
  const ServerCard({super.key});
  @override
  State<ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<ServerCard> {
  late final Workspaces workspaces = WorkspacesScope.read(context);
  late final url = TextEditingController(
    text: workspaces.server == null ? '' : '${workspaces.server!.base}',
  );
  final key = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    url.dispose();
    key.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } on SyncException catch (e) {
      error = e.message;
    } on UserError catch (e) {
      error = e.message;
    } on PlatformException {
      error = 'Prihlásenie sa nepodarilo bezpečne uložiť.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final workspaces = WorkspacesScope.of(context)!;
    final account = workspaces.account;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text('Firemný server', style: display(19)),
          if (error != null) WarningBox(error!),
          ...switch (workspaces.connecting) {
            final connect? => _waiting(workspaces, connect),
            null when account == null || workspaces.signedOut => _signIn(
              account,
            ),
            _ => _signedIn(workspaces, account!),
          },
        ],
      ),
    );
  }

  List<Widget> _signIn(ServerAccount? account) => [
    Text(
      account == null
          ? 'Ak vaša firma používa vlastný server, prihláste sa naň. Čas '
                'a nastavenia potom budú rovnaké vo všetkých zariadeniach aj na '
                'webe. Súkromné záznamy ostanú oddelené.'
          : 'Prihlásenie konta ${account.email} skončilo. Prihláste sa znova, '
                'neodoslané zmeny sa potom pošlú.',
      style: _muted(context),
    ),
    AppField(
      controller: url,
      label: 'Adresa servera',
      hint: 'https://tracker.priklad.sk',
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _run(() => workspaces.signIn(url.text)),
    ),
    if (url.text.trim().toLowerCase().startsWith('http://'))
      Text(
        'Adresa http nie je šifrovaná, prihlásenie by sa dalo po ceste '
        'odchytiť.',
        style: TextStyle(fontSize: 13, color: context.c.warning),
      ),
    Align(
      alignment: Alignment.centerLeft,
      child: AppButton(
        'Prihlásiť sa cez prehliadač',
        kind: Kind.primary,
        icon: Icons.open_in_new_rounded,
        onPressed: busy ? null : () => _run(() => workspaces.signIn(url.text)),
      ),
    ),
  ];

  List<Widget> _waiting(Workspaces workspaces, ServerConnect connect) => [
    Text(
      'V prehliadači sa otvorila stránka servera. Prihláste sa a potvrďte '
      'appku, ak je na stránke rovnaký kód:',
      style: _muted(context),
    ),
    SelectableText(connect.code, style: display(26)),
    Row(
      spacing: 8,
      children: [
        AppButton(
          'Otvoriť stránku znova',
          onPressed: () => workspaces.desktop.openUrl(connect.url),
        ),
        AppButton(
          'Zrušiť',
          kind: Kind.ghost,
          onPressed: workspaces.cancelSignIn,
        ),
      ],
    ),
  ];

  List<Widget> _signedIn(Workspaces workspaces, ServerAccount account) {
    final app = AppScope.of(context);
    final base = workspaces.server!.base;
    void page(String path) => workspaces.onServer
        ? app.desktop.leave(path)
        : app.desktop.openUrl('${base.resolve(path)}');
    return [
      _Fact('Prihlásenie', account.email),
      if (!workspaces.onServer) _Fact('Server', base.authority),
      if (app.workplace != null)
        _Fact(
          'Naposledy',
          app.devicesSyncedAt == null
              ? 'zatiaľ nie'
              : 'synchronizované o ${clock(app.devicesSyncedAt!)}',
        ),
      if (app.workplace != null && app.devicesError != null)
        WarningBox(app.devicesError!),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          AppButton('Moje konto', onPressed: () => page('/konto')),
          if (account.companies.any((c) => c.admin))
            AppButton('Administrácia', onPressed: () => page('/admin')),
          AppButton(
            'Odhlásiť',
            kind: Kind.ghost,
            onPressed: busy ? null : () => _run(workspaces.signOut),
          ),
        ],
      ),
      Text(
        'Pri odhlásení sa údaje firiem z tohto ${app.desktop.isBrowser ? 'prehliadača' : 'počítača'} zmažú, na serveri ostanú.',
        style: _muted(context),
      ),
    ];
  }
}

/// Firmy konta, prepnutie a pripojenie do ďalšej kľúčom.
class CompaniesCard extends StatefulWidget {
  const CompaniesCard({super.key});
  @override
  State<CompaniesCard> createState() => _CompaniesCardState();
}

class _CompaniesCardState extends State<CompaniesCard> {
  final key = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    key.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await WorkspacesScope.read(context).join(key.text);
      key.clear();
    } on SyncException catch (e) {
      error = e.message;
    } on UserError catch (e) {
      error = e.message;
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final workspaces = WorkspacesScope.of(context)!;
    if (workspaces.account == null || workspaces.signedOut) {
      return const SizedBox.shrink();
    }
    final c = context.c;
    Widget row(String name, String text, int? id, {bool usable = true}) =>
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: semi.copyWith(fontSize: 15)),
                    Text(text, style: _muted(context)),
                  ],
                ),
              ),
              if (id == workspaces.companyId)
                Text('Otvorená', style: semi.copyWith(color: c.primary))
              else if (usable)
                AppButton(
                  'Prepnúť',
                  height: 34,
                  onPressed: () => openWorkspace(context, id),
                ),
            ],
          ),
        );
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Firmy', style: display(19)),
          const SizedBox(height: 14),
          for (final company in workspaces.companies)
            row(
              company.name,
              company.pending
                  ? 'Čaká na schválenie správcom firmy'
                  : !company.active
                  ? 'Prístup je pozastavený'
                  : company.admin
                  ? 'Ste správca'
                  : 'Ste zamestnanec',
              company.id,
              usable: company.active,
            ),
          if (!workspaces.onServer)
            row('Súkromné', 'Záznamy mimo firemného servera', null),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              Expanded(
                child: AppField(
                  controller: key,
                  label: 'Pripojiť sa k ďalšej firme',
                  hint: 'Kľúč firmy, XXXX-XXXX-XXXX',
                  onSubmitted: (_) => _join(),
                ),
              ),
              AppButton('Požiadať', height: 44, onPressed: busy ? null : _join),
            ],
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                error!,
                style: TextStyle(fontSize: 13, color: c.error),
              ),
            ),
        ],
      ),
    );
  }
}
