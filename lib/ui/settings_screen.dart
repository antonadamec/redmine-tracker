import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/format.dart';
import '../domain/holidays.dart';
import '../domain/models.dart';
import '../redmine/redmine_client.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart';
import 'absence_dialog.dart';
import 'company_admin.dart';
import 'entry_dialogs.dart';
import 'issue_link.dart';
import 'masks.dart';
import 'server_ui.dart';
import 'sync_settings.dart';
import 'theme.dart';
import 'time_fields.dart';
import 'widgets.dart';

enum SettingsTab { general, fund, sync, server, company }

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.tab});

  /// Ktorá karta sa má otvoriť.
  final SettingsTab? tab;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SettingsTab tab =
      widget.tab ??
      (AppScope.read(context).invited ? SettingsTab.sync : SettingsTab.general);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final browser = app.desktop.isBrowser;
    // Firma sa spravuje na webe, na Windows netreba.
    final admin = browser && app.isAdmin;
    final private = app.workplace == null;
    // Samostatný web sa na cudzí server neprihlasuje, ten má vlastný tracker.
    final server = WorkspacesScope.of(context) != null && !(browser && private);
    if (!admin && tab == SettingsTab.company) tab = SettingsTab.sync;
    final columns = switch (tab) {
      SettingsTab.general => [
        [
          if (private)
            const _ConnectionCard()
          else
            const _Section('Pripojenie', [CompanyRedmine()]),
          const _ActivityCard(),
          const _ThemeCard(),
        ],
        [const _IdleCard(), if (!browser) const _WindowsCard()],
      ],
      SettingsTab.fund => const [
        [_FundCard(), _HolidaysCard()],
        [_AbsenceTypesCard(), _BalanceCard()],
      ],
      SettingsTab.sync => const [
        [SyncCard()],
        [SyncGuideCard()],
      ],
      SettingsTab.server => const [
        [CompaniesCard()],
        [ServerCard()],
      ],
      SettingsTab.company => const [
        [CompanyCard(), InvitationCard()],
        [MembersCard()],
      ],
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      children: [
        Row(
          spacing: 20,
          children: [
            Text('Nastavenia', style: display(26)),
            Segmented<SettingsTab>(
              options: {
                SettingsTab.general: 'Všeobecné',
                SettingsTab.fund: 'Pracovný fond',
                if (private) SettingsTab.sync: 'Synchronizácia',
                if (server)
                  SettingsTab.server: private ? 'Firemný server' : 'Firma',
                if (admin) SettingsTab.company: 'Správa firmy',
              },
              value: tab,
              onChanged: (v) => setState(() => tab = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            for (final col in columns)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: col,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: display(19)),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.title, this.text, this.control);
  final String title, text;
  final Widget control;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.c.line)),
    ),
    child: Row(
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: semi.copyWith(fontSize: 15)),
              Text(text, style: _hint(context)),
            ],
          ),
        ),
        control,
      ],
    ),
  );
}

TextStyle _hint(BuildContext context) =>
    TextStyle(fontSize: 14, color: context.c.muted);

class _Toggle extends StatelessWidget {
  const _Toggle(this.title, this.text, this.value, this.set);
  final String title, text;
  final bool value;
  final void Function(Settings s, bool v) set;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: _Line(
      title,
      text,
      Switch(
        value: value,
        onChanged: (v) => AppScope.read(context).saveSettings((s) => set(s, v)),
      ),
    ),
  );
}

class _ConnectionCard extends StatefulWidget {
  const _ConnectionCard();
  @override
  State<_ConnectionCard> createState() => _ConnectionCardState();
}

class _ConnectionCardState extends State<_ConnectionCard> {
  late final AppController app = AppScope.read(context);
  late final url = TextEditingController(
    text: app.settings.url.isEmpty ? app.company?.redmineUrl : app.settings.url,
  );
  final key = TextEditingController();
  bool show = false, busy = false;
  String? error, ok;

  @override
  void dispose() {
    url.dispose();
    key.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      busy = true;
      error = ok = null;
    });
    try {
      final user = await app.connect(url.text, key.text);
      if (!mounted) return;
      key.clear();
      url.text = app.settings.url;
      ok = 'Pripojené ako ${user.name}';
    } on RedmineException catch (e) {
      error = e.message;
    } on UserError catch (e) {
      error = e.message;
    } on PlatformException {
      error = 'Kľúč sa nepodarilo bezpečne uložiť.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Section('Pripojenie', [
      AppField(
        controller: url,
        label: 'Adresa Redmine',
        hint: 'https://redmine.priklad.sk',
        onChanged: (_) => setState(() {}),
      ),
      if (url.text.trim().toLowerCase().startsWith('http://'))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Adresa http nie je šifrovaná, kľúč by sa dal po ceste odchytiť.',
            style: TextStyle(fontSize: 13, color: c.warning),
          ),
        ),
      const SizedBox(height: 14),
      AppField(
        controller: key,
        label: 'API kľúč',
        obscure: !show,
        hint: app.hasApiKey ? 'Uložený. Sem napíšte len nový.' : null,
        onSubmitted: (_) => _test(),
        suffix: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: AppButton.icon(
            show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            tooltip: show ? 'Skryť' : 'Zobraziť',
            height: 34,
            radius: 4,
            onPressed: () => setState(() => show = !show),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        'Kľúč nájdete v Redmine v časti Môj účet. ${app.desktop.isBrowser ? 'Uloží sa len v tomto prehliadači, preto ho '
                  'nezadávajte na cudzom počítači.' : 'Uloží sa do zabezpečeného úložiska Windows.'}',
        style: _hint(context),
      ),
      const SizedBox(height: 14),
      Row(
        spacing: 12,
        children: [
          AppButton(
            busy ? 'Pripájam…' : 'Otestovať pripojenie',
            kind: Kind.primary,
            onPressed: busy ? null : _test,
          ),
          Expanded(
            child: Text(
              error ??
                  ok ??
                  (app.me == null ? '' : 'Pripojené ako ${app.me!.name}'),
              style: semi.copyWith(color: error != null ? c.error : c.primary),
            ),
          ),
        ],
      ),
    ]);
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return _Section('Predvolená aktivita', [
      AppSelect<int>(
        placeholder: app.activities.isEmpty
            ? 'Aktivity sa načítajú po pripojení na Redmine'
            : 'Podľa posledného záznamu',
        options: [for (final a in app.activities) (a.id, a.name)],
        value: app.defaultActivity?.id,
        onChanged: (v) => app.saveSettings((s) => s.activityId = v),
      ),
      const SizedBox(height: 10),
      Text(
        'Dostane ju každý nový záznam. Pri pokračovaní v existujúcom zázname '
        'ostane jeho aktivita.',
        style: _hint(context),
      ),
    ]);
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return _Section('Vzhľad', [
      Segmented<AppTheme>(
        expand: true,
        options: {
          AppTheme.system: app.desktop.isBrowser
              ? 'Podľa systému'
              : 'Podľa Windows',
          AppTheme.light: 'Svetlý',
          AppTheme.dark: 'Tmavý',
        },
        value: app.settings.theme,
        onChanged: (v) => app.saveSettings((s) => s.theme = v),
      ),
    ]);
  }
}

class _IdleCard extends StatefulWidget {
  const _IdleCard();
  @override
  State<_IdleCard> createState() => _IdleCardState();
}

class _IdleCardState extends State<_IdleCard> {
  late final minutes = TextEditingController(
    text: '${AppScope.read(context).settings.idleMinutes}',
  );
  Timer? _typing;

  /// Hodnotu mohlo zmeniť aj iné zariadenie.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final saved = '${AppScope.of(context).settings.idleMinutes}';
    if (_typing == null && minutes.text != saved) minutes.text = saved;
  }

  @override
  void dispose() {
    if (_typing != null) _save();
    minutes.dispose();
    super.dispose();
  }

  late final _app = AppScope.read(context);
  void _save() {
    _typing?.cancel();
    _typing = null;
    final n = int.tryParse(minutes.text) ?? 0;
    if (n > 0) unawaited(_app.saveSettings((s) => s.idleMinutes = n));
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    final browser = app.desktop.isBrowser;
    return _Section('Nečinnosť', [
      _Line(
        browser ? 'Opýtať sa po' : 'Zastaviť časovač po',
        browser
            ? 'Keď bola karta tak dlho zatvorená alebo počítač spal.'
            : 'Koniec záznamu sa nastaví na poslednú aktivitu.',
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            SizedBox(
              width: 70,
              child: AppField(
                controller: minutes,
                align: TextAlign.center,
                formatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                // Rozpísané číslo, napríklad 1 z 15, by na inom počítači
                // mohlo zastaviť časovač.
                onChanged: (_) {
                  _typing?.cancel();
                  _typing = Timer(const Duration(seconds: 1), _save);
                },
              ),
            ),
            const Text('min'),
          ],
        ),
      ),
      _Toggle(
        browser
            ? 'Uspanie a hibernácia'
            : 'Zamknutie počítača, uspanie a hibernácia',
        'Berú sa ako nečinnosť od poslednej aktivity pred nimi.',
        app.settings.awayCountsAsIdle,
        (s, v) => s.awayCountsAsIdle = v,
      ),
      const SizedBox(height: 6),
      Text(
        browser
            ? 'Prehliadač nevidí, či pracujete v inom okne, preto web '
                  'nečinnosť ani zamknutie počítača nesleduje. To vie len '
                  'appka pre Windows.'
            : 'Sleduje sa len čas poslednej aktivity, nie klávesy, okná ani '
                  'obrazovka.',
        style: _hint(context),
      ),
    ]);
  }
}

class _WindowsCard extends StatelessWidget {
  const _WindowsCard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hotkey = app.settings.hotkey;
    return _Section('Windows', [
      _Toggle(
        'Spustiť po štarte Windows',
        'Appka sa otvorí skrytá v lište.',
        app.settings.autostart,
        (s, v) => s.autostart = v,
      ),
      _Toggle(
        'Zatvorenie okna appku len skryje',
        'Časovač beží ďalej, ovláda sa z ikony v lište.',
        app.settings.closeToTray,
        (s, v) => s.closeToTray = v,
      ),
      _Line(
        'Štart a stop odkiaľkoľvek',
        app.hotkeyFailed
            ? 'Skratku $hotkey už používa iný program, vyberte inú.'
            : 'Spustí naposledy použitú úlohu alebo zastaví bežiacu.',
        AppButton(
          hotkey.isEmpty ? 'Nastaviť' : hotkey.replaceAll('+', ' + '),
          onPressed: () => openDialog<void>(context, const _HotkeyDialog()),
        ),
      ),
    ]);
  }
}

class _HotkeyDialog extends StatefulWidget {
  const _HotkeyDialog();
  @override
  State<_HotkeyDialog> createState() => _HotkeyDialogState();
}

class _HotkeyDialogState extends State<_HotkeyDialog> {
  String? combo;

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.handled;
    final k = HardwareKeyboard.instance;
    // Písmená a číslice sa berú podľa fyzického klávesu, aby slovenské
    // rozloženie nedávalo namiesto číslic písmená s diakritikou.
    final name = RegExp(r'^(?:Key|Digit) ([A-Z0-9])$')
        .firstMatch(e.physicalKey.debugName ?? '')
        ?.group(1);
    final f = RegExp(r'^F([1-9]|1[0-2])$')
        .firstMatch(e.logicalKey.keyLabel)
        ?.group(0);
    final key = name ?? f;
    final strong = k.isControlPressed || k.isAltPressed;
    if (key != null && strong) {
      setState(
        () => combo = [
          if (k.isControlPressed) 'Ctrl',
          if (k.isAltPressed) 'Alt',
          if (k.isShiftPressed) 'Shift',
          key,
        ].join('+'),
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    void save(String v) {
      app.saveSettings((s) => s.hotkey = v);
      Navigator.pop(context);
    }

    return AppDialog(
      title: 'Klávesová skratka',
      width: 480,
      actions: [
        dialogButton(
          'Bez skratky',
          kind: Kind.ghost,
          onPressed: () => save(''),
        ),
        const Spacer(),
        dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
        dialogButton(
          'Uložiť',
          kind: Kind.primary,
          onPressed: combo == null ? null : () => save(combo!),
        ),
      ],
      children: [
        Text(
          'Stlačte skratku s Ctrl alebo Alt, napríklad Ctrl + Alt + T.',
          style: TextStyle(color: context.c.muted),
        ),
        Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: Container(
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.c.bg,
              borderRadius: BorderRadius.circular(dialogInner),
            ),
            child: Text(
              (combo ?? app.settings.hotkey).replaceAll('+', ' + '),
              style: display(24),
            ),
          ),
        ),
      ],
    );
  }
}

// ---- Pracovný fond

class _FundCard extends StatefulWidget {
  const _FundCard();
  @override
  State<_FundCard> createState() => _FundCardState();
}

class _FundCardState extends State<_FundCard> {
  late final AppController app = AppScope.read(context);
  late final hours = [
    for (final m in app.currentFund?.week ?? List.filled(7, 0))
      TextEditingController(text: hm(m)),
  ];
  late final from = TextEditingController(text: fieldDate(monthOf(app.today)));
  String? error;

  @override
  void dispose() {
    for (final t in [...hours, from]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final week = [for (final t in hours) parseDuration(t.text)];
    final day = parseSkDate(from.text);
    if (day == null || week.any((m) => m == null || m > 1440)) {
      return setState(
        () => error = 'Hodiny napíšte v tvare 8:00 a dátum 1. 12. 2026.',
      );
    }
    setState(() => error = null);
    await app.db
        .into(app.db.fundVersions)
        .insertOnConflictUpdate(
          FundVersionsCompanion.insert(
            validFrom: day,
            mon: week[0]!,
            tue: week[1]!,
            wed: week[2]!,
            thu: week[3]!,
            fri: week[4]!,
            sat: week[5]!,
            sun: week[6]!,
          ),
        );
    app.notice.value = 'Denný fond platí od ${skDate(day)}.';
  }

  @override
  Widget build(BuildContext context) {
    final versions = AppScope.of(context).fundVersions;
    return _Section('Denný fond', [
      if (error != null) ...[WarningBox(error!), const SizedBox(height: 12)],
      Row(
        spacing: 8,
        children: [
          for (final (i, t) in hours.indexed)
            Expanded(
              child: AppField(
                controller: t,
                label: weekdaysShort[i],
                align: TextAlign.center,
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 12,
        children: [
          SizedBox(
            width: 170,
            child: DateField(controller: from, label: 'Platí od'),
          ),
          AppButton(
            'Uložiť fond',
            kind: Kind.primary,
            height: 42,
            onPressed: _save,
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        'Zmena neprepočíta dni pred týmto dátumom. Deň s fondom 0:00 je voľný.',
        style: _hint(context),
      ),
      if (versions.length > 1) ...[
        const SizedBox(height: 10),
        for (final v in versions.skip(1))
          _Line(
            'Od ${skDate(v.validFrom)}',
            v.week.map(hm).join('  '),
            AppButton.icon(
              Icons.delete_outline_rounded,
              tooltip: 'Zmazať túto zmenu fondu',
              onPressed: () => app.db.delete(app.db.fundVersions).delete(v),
            ),
          ),
      ],
    ]);
  }
}

class _HolidaysCard extends StatelessWidget {
  const _HolidaysCard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final year = app.today.year;
    final custom = {for (final h in app.customHolidays) h.day: h};
    final all = {
      ...slovakHolidays(year),
      ...slovakHolidays(year + 1),
      for (final h in custom.values) h.day: h.name,
    };
    final next = [
      for (final d in all.keys)
        if (!d.isBefore(app.today)) d,
    ]..sort();
    return _Section('Dni pracovného pokoja', [
      for (final d in next.take(8))
        Container(
          constraints: const BoxConstraints(minHeight: 34),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            spacing: 14,
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  skDate(d),
                  style: numeric.copyWith(fontSize: 14, color: c.muted),
                ),
              ),
              Expanded(
                child: Text(all[d]!, style: semi.copyWith(fontSize: 14)),
              ),
              if (custom.containsKey(d))
                AppButton.icon(
                  Icons.close_rounded,
                  tooltip: 'Odobrať vlastný deň',
                  height: 30,
                  onPressed: () =>
                      app.db.delete(app.db.customHolidays).delete(custom[d]!),
                ),
            ],
          ),
        ),
      const SizedBox(height: 10),
      Text(
        'Slovenské sviatky sa dopĺňajú podľa roka. 1. september '
        'a 17. november sú pracovné dni. 8. máj a 15. september boli pracovné '
        'v roku 2026, od roku 2027 sú opäť voľné.',
        style: _hint(context),
      ),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: AppButton(
          'Pridať vlastný deň',
          icon: Icons.add_rounded,
          height: 36,
          onPressed: () => openDialog<void>(context, const _HolidayDialog()),
        ),
      ),
    ]);
  }
}

class _HolidayDialog extends StatefulWidget {
  const _HolidayDialog();
  @override
  State<_HolidayDialog> createState() => _HolidayDialogState();
}

class _HolidayDialogState extends State<_HolidayDialog> {
  final date = TextEditingController();
  final name = TextEditingController(text: 'Celofiremné voľno');
  String? error;

  @override
  void dispose() {
    date.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final d = parseSkDate(date.text);
    if (d == null) {
      return setState(() => error = 'Dátum napíšte v tvare 31. 12. 2026.');
    }
    final db = AppScope.read(context).db;
    await db
        .into(db.customHolidays)
        .insertOnConflictUpdate(
          CustomHolidaysCompanion.insert(day: d, name: name.text.trim()),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Vlastný voľný deň',
    width: 440,
    actions: [
      const Spacer(),
      dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
      dialogButton('Pridať', kind: Kind.primary, onPressed: _save),
    ],
    children: [
      if (error != null) WarningBox(error!),
      DateField(controller: date, radius: dialogInner, autofocus: true),
      AppField(controller: name, label: 'Názov', radius: dialogInner),
    ],
  );
}

class _AbsenceTypesCard extends StatelessWidget {
  const _AbsenceTypesCard();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return _Section('Neprítomnosti', [
      Text(
        'Keď typu vyberiete úlohu, jeho čas sa bude zapisovať do nej a pôjde '
        'do Redmine ako bežný záznam.',
        style: _hint(context),
      ),
      const SizedBox(height: 12),
      for (final t in app.absenceTypes) _AbsenceTypeRow(t),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: AppButton(
          'Pridať typ',
          icon: Icons.add_rounded,
          height: 36,
          onPressed: () => openDialog<void>(context, const _TypeDialog()),
        ),
      ),
    ]);
  }
}

class _AbsenceTypeRow extends StatelessWidget {
  const _AbsenceTypeRow(this.type);
  final AbsenceType type;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final db = app.db;
    final issue = type.issueId == null ? null : app.issueRef(type.issueId);
    Future<void> choose() async {
      final r = await pickIssue(context);
      if (r != null) await app.setAbsenceIssue(type, r);
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.c.line)),
      ),
      child: Column(
        spacing: 4,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(child: Text(type.name, style: semi)),
              SizedBox(
                width: 250,
                child: AppSelect<AbsenceEffect>(
                  height: 38,
                  options: [for (final e in AbsenceEffect.values) (e, e.label)],
                  value: type.effect,
                  onChanged: (v) =>
                      (db.update(db.absenceTypes)
                            ..where((x) => x.id.equals(type.id)))
                          .write(AbsenceTypesCompanion(effect: Value(v))),
                ),
              ),
            ],
          ),
          Row(
            children: [
              if (issue == null)
                Expanded(
                  child: Text('Bez úlohy v Redmine', style: _hint(context)),
                )
              else
                Expanded(
                  child: IssueText(issue, maxLines: 1, style: _hint(context)),
                ),
              const SizedBox(width: 8),
              if (issue == null)
                AppButton(
                  'Vybrať úlohu',
                  kind: Kind.ghost,
                  height: 34,
                  onPressed: choose,
                )
              else ...[
                AppButton.icon(
                  Icons.edit_outlined,
                  tooltip: 'Vybrať inú úlohu',
                  height: 34,
                  onPressed: choose,
                ),
                AppButton.icon(
                  Icons.close_rounded,
                  tooltip: 'Nezapisovať do úlohy',
                  height: 34,
                  onPressed: () => app.setAbsenceIssue(type, null),
                ),
              ],
              const SizedBox(width: 8),
              AppButton(
                'Pridať záznam',
                icon: Icons.add_rounded,
                height: 34,
                onPressed: () => openDialog<void>(
                  context,
                  issue == null
                      ? AbsenceDialog(day: app.today, typeId: type.id)
                      : EntryDialog(
                          day: app.today,
                          issue: issue,
                          minutes: app.fullDay(app.today),
                          text: AppController.absenceComment(type),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TypeDialog extends StatefulWidget {
  const _TypeDialog();
  @override
  State<_TypeDialog> createState() => _TypeDialogState();
}

class _TypeDialogState extends State<_TypeDialog> {
  final name = TextEditingController();
  AbsenceEffect effect = AbsenceEffect.worked;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Nový typ neprítomnosti',
    width: 440,
    actions: [
      const Spacer(),
      dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
      dialogButton(
        'Pridať',
        kind: Kind.primary,
        onPressed: name.text.trim().isEmpty
            ? null
            : () {
                final db = AppScope.read(context).db;
                unawaited(
                  db
                      .into(db.absenceTypes)
                      .insert(
                        AbsenceTypesCompanion.insert(
                          name: name.text.trim(),
                          effect: effect,
                        ),
                      ),
                );
                Navigator.pop(context);
              },
      ),
    ],
    children: [
      AppField(
        controller: name,
        label: 'Názov',
        radius: dialogInner,
        autofocus: true,
        onChanged: (_) => setState(() {}),
      ),
      AppSelect<AbsenceEffect>(
        label: 'Vplyv na zostatok',
        radius: dialogInner,
        options: [for (final e in AbsenceEffect.values) (e, e.label)],
        value: effect,
        onChanged: (v) => setState(() => effect = v),
      ),
    ],
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final carry = app.settings.carryFrom;
    final last = app.lastSync == null
        ? ''
        : ' Naposledy o ${clock(app.lastSync!)}.';
    return _Section('Zostatok', [
      _Line(
        'Čas zapísaný priamo v Redmine',
        'Načíta sa pri otvorení appky a každých 15 minút.$last Čo odoslala '
            'appka, sa nezaráta dvakrát.',
        AppButton(
          app.syncing ? 'Načítavam…' : 'Načítať',
          height: 36,
          onPressed: app.connected && !app.syncing ? app.refresh : null,
        ),
      ),
      _Toggle(
        'Počítať aj neodoslaný čas a bežiaci časovač',
        'Vypnuté počíta len čas, ktorý už je v Redmine.',
        app.settings.countDrafts,
        (s, v) => s.countDrafts = v,
      ),
      _Toggle(
        'Prenášať zostatok do ďalšieho mesiaca',
        carry == null
            ? 'Vypnuté začína každý mesiac od nuly.'
            : 'Prenáša sa od mesiaca ${months[carry.month - 1].toLowerCase()} '
                  '${carry.year}.',
        carry != null,
        (s, v) => s.carryFrom = v ? monthOf(app.today) : null,
      ),
    ]);
  }
}
