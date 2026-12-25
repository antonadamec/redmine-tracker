import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../export/report.dart';
import '../services/app_controller.dart';
import '../services/issue_search.dart';
import '../server/workspaces.dart';
import '../services/timer_service.dart';
import 'export_screen.dart';
import 'issue_link.dart';
import 'overview_screen.dart';
import 'server_ui.dart';
import 'settings_screen.dart';
import 'tape.dart';
import 'tasks_screen.dart';
import 'theme.dart';
import 'timer_band.dart';
import 'widgets.dart';

/// Appka s firmami. Po prepnutí sa obrazovky postavia odznova, aby v nich
/// neostalo nič z predošlej firmy.
class WorkspacesApp extends StatelessWidget {
  const WorkspacesApp({
    super.key,
    required this.workspaces,
    this.windowButtons,
    this.dragArea,
  });
  final Workspaces workspaces;
  final Widget? windowButtons;
  final Widget Function(Widget child)? dragArea;

  @override
  Widget build(BuildContext context) => WorkspacesScope(
    workspaces: workspaces,
    child: Builder(
      builder: (context) {
        final app = WorkspacesScope.of(context)!.app;
        return RedmineTrackerApp(
          key: ObjectKey(app),
          app: app,
          windowButtons: windowButtons,
          dragArea: dragArea,
        );
      },
    ),
  );
}

class RedmineTrackerApp extends StatelessWidget {
  const RedmineTrackerApp({
    super.key,
    required this.app,
    this.windowButtons,
    this.dragArea,
  });
  final AppController app;

  /// Tlačidlá okna vpravo hore. Zostávajú dostupné aj nad dialógmi.
  final Widget? windowButtons;

  /// Obalí plochu, za ktorú sa dá okno ťahať.
  final Widget Function(Widget child)? dragArea;

  @override
  Widget build(BuildContext context) => AppScope(
    app: app,
    child: Builder(
      builder: (context) => _material(
        themeMode: switch (AppScope.of(context).settings.theme) {
          AppTheme.system => ThemeMode.system,
          AppTheme.light => ThemeMode.light,
          AppTheme.dark => ThemeMode.dark,
        },
        windowButtons: windowButtons,
        home: Shell(dragArea: dragArea),
      ),
    ),
  );
}

MaterialApp _material({
  required Widget home,
  ThemeMode themeMode = ThemeMode.system,
  Widget? windowButtons,
}) => MaterialApp(
  title: 'Redmine Tracker',
  debugShowCheckedModeBanner: false,
  locale: const Locale('sk'),
  supportedLocales: const [Locale('sk')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: buildTheme(Brightness.light),
  darkTheme: buildTheme(Brightness.dark),
  themeMode: themeMode,
  builder: windowButtons == null
      ? null
      : (_, child) => Stack(
          children: [
            child!,
            Positioned(top: 0, right: 0, child: windowButtons),
          ],
        ),
  home: home,
);

/// Náhrada celej appky, keď sa nepodarí otvoriť uložené dáta.
class StartError extends StatelessWidget {
  const StartError(
    this.error, {
    super.key,
    this.title = 'Appku sa nepodarilo spustiť',
    this.text =
        'Uložené záznamy sa nezmenili. Skúste appku zavrieť a otvoriť znova.',
    this.windowButtons,
    this.dragArea,
  });
  final String error, title, text;
  final Widget? windowButtons;
  final Widget Function(Widget child)? dragArea;

  @override
  Widget build(BuildContext context) => _material(
    windowButtons: windowButtons,
    home: Scaffold(
      body: Column(
        children: [
          _TitleBar(dragArea: dragArea),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(title, style: display(26)),
                    if (text.isNotEmpty) Text(text),
                    SelectableText(error, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _TitleBar extends StatelessWidget {
  const _TitleBar({this.dragArea, this.navigation});
  final Widget Function(Widget child)? dragArea;
  final Widget? navigation;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    color: context.c.card,
    child: Stack(
      children: [
        // Plocha na ťahanie je pod navigáciou, inak by čakala na dvojklik
        // a tlačidlá by reagovali oneskorene.
        if (dragArea != null)
          Positioned.fill(child: dragArea!(const SizedBox.expand())),
        Positioned.fill(
          child: Row(
            children: [
              const SizedBox(width: 16),
              const IgnorePointer(child: AppName()),
              const SizedBox(width: 20),
              if (navigation != null) const WorkspaceSwitch(),
              ?navigation,
            ],
          ),
        ),
      ],
    ),
  );
}

enum Screen { tasks, overview, export, settings }

class Shell extends StatefulWidget {
  const Shell({super.key, this.dragArea});
  final Widget Function(Widget child)? dragArea;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late final AppController app = AppScope.read(context);
  late final search = IssueSearch(app);
  final exportFilter = ExportFilter();
  late Screen screen =
      app.workplace != null ||
          !app.invited && (app.connected || app.settings.url.isNotEmpty)
      ? Screen.tasks
      : Screen.settings;
  bool _idleOpen = false;
  SettingsTab? _settingsTab;

  @override
  void initState() {
    super.initState();
    app.notice.addListener(_showNotice);
    app.timer.addListener(_checkIdle);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIdle();
      _askKey();
    });
  }

  @override
  void dispose() {
    app.notice.removeListener(_showNotice);
    app.timer.removeListener(_checkIdle);
    search.dispose();
    super.dispose();
  }

  void _showNotice() {
    final text = app.notice.value;
    if (text == null || !mounted) return;
    final issue = app.noticeIssue;
    app.noticeIssue = null;
    app.notice.value = null;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          persist: false,
          action: issue == null
              ? null
              : SnackBarAction(
                  label: 'Otvoriť v prehliadači',
                  onPressed: () => app.openIssue(issue),
                ),
        ),
      );
  }

  /// Firma má Redmine, ale jej človek ešte nezadal svoj kľúč.
  void _askKey() {
    if (!mounted ||
        app.workplace == null ||
        app.hasApiKey ||
        app.settings.url.isEmpty) {
      return;
    }
    openDialog<void>(context, const RedmineKeyDialog());
  }

  Future<void> _checkIdle() async {
    if (_idleOpen || app.timer.idle?.returnedAt == null || !mounted) return;
    _idleOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x75101C1B),
      builder: (_) => const PopScope(canPop: false, child: IdleDialog()),
    );
    _idleOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final navigation = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final (s, label) in const [
          (Screen.tasks, 'Úlohy'),
          (Screen.overview, 'Dnes / Týždeň / Mesiac'),
          (Screen.export, 'Export'),
          (Screen.settings, 'Nastavenia'),
        ])
          Semantics(
            selected: s == screen,
            child: TextButton(
              onPressed: () => setState(() {
                screen = s;
                _settingsTab = null;
              }),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: s == screen ? c.ink : c.muted,
                backgroundColor: s == screen ? c.soft : Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Red Hat Text',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(label),
            ),
          ),
      ],
    );
    return Scaffold(
      body: Column(
        children: [
          _TitleBar(dragArea: widget.dragArea, navigation: navigation),
          const TimerBand(),
          SignedOutBox(
            onSignIn: () => setState(() {
              _settingsTab = SettingsTab.server;
              screen = Screen.settings;
            }),
          ),
          if (app.syncError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: WarningBox(
                '${app.syncError} Čas sa ďalej ukladá v tomto ${app.here}.',
                action: AppButton(
                  'Skúsiť znova',
                  height: 34,
                  onPressed: app.connected && !app.syncing ? app.refresh : null,
                ),
              ),
            ),
          Expanded(
            child: switch (screen) {
              Screen.tasks => TasksScreen(
                key: ValueKey(app.client),
                search: search,
                onSetup: () => setState(() => screen = Screen.settings),
              ),
              Screen.overview => const OverviewScreen(),
              Screen.export => ExportScreen(filter: exportFilter),
              Screen.settings => SettingsScreen(
                key: ValueKey(_settingsTab),
                tab: _settingsTab,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class AppName extends StatelessWidget {
  const AppName({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      Image.asset('assets/icons/app.png', width: 20, height: 20),
      Text('Redmine Tracker', style: semi.copyWith(fontSize: 14)),
    ],
  );
}

class IdleDialog extends StatefulWidget {
  const IdleDialog({super.key});
  @override
  State<IdleDialog> createState() => _IdleDialogState();
}

class _IdleDialogState extends State<IdleDialog> {
  late final AppController app = AppScope.read(context);
  late final IdlePeriod idle = app.timer.idle!;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    app.timer.addListener(_changed);
  }

  @override
  void dispose() {
    app.timer.removeListener(_changed);
    super.dispose();
  }

  /// Rozhodnúť sa dá aj mimo okna, napríklad štartom inej úlohy z lišty.
  void _changed() {
    if (app.timer.idle == null && !_closed) {
      _closed = true;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = app.issueRef(idle.issueId);
    final back = idle.returnedAt!;
    final away = back.difference(idle.since);
    final minutes = away.inMinutes;
    final long = minutes >= 60
        ? '${hm(minutes)} h'
        : plural(minutes, 'minútu', 'minúty', 'minút');
    final sameDay = dayOf(back) == dayOf(idle.start);
    final day = dayOf(idle.start);
    final a = minuteOfDay(idle.start, day);
    final s = minuteOfDay(idle.since, day);
    final b = minuteOfDay(back, day);
    final since = dayOf(idle.since) == app.today
        ? clock(idle.since)
        : '${clock(idle.since)} (${skDate(idle.since)})';
    void choose(IdleChoice c) => app.timer.resolveIdle(c);
    return AppDialog(
      title: 'Boli ste preč $long',
      width: 560,
      children: [
        IssueText(
          issue,
          before: 'Časovač na „',
          after:
              '${issue.isNone ? '' : ' '}${issue.subject}“ sme zastavili o '
              '$since, pri poslednej aktivite.',
          style: TextStyle(color: context.c.muted),
        ),
        if (sameDay)
          DayTape(
            height: 52,
            hours: (a ~/ 60, (b ~/ 60) + 1),
            segments: [
              TapeSegment(a, s, TapeStyle.running, hm(s - a)),
              TapeSegment(s, b, TapeStyle.away, 'preč ${hm(b - s)}'),
            ],
          ),
        ChoiceTile(
          primary: true,
          title: 'Pokračovať',
          text:
              'Čas preč sa nezapočíta. Od ${clock(back)} beží nový záznam na '
              'tej istej úlohe.',
          onTap: () => choose(IdleChoice.resume),
        ),
        ChoiceTile(
          title: 'Ponechať nečinný čas',
          text:
              'Záznam pokračuje od ${clock(idle.start)} bez prerušenia, '
              'teraz ${hm(back.difference(idle.start).inMinutes)}.',
          onTap: () => choose(IdleChoice.keep),
        ),
        ChoiceTile(
          title: 'Zahodiť nečinný čas',
          text:
              'Záznam skončí o ${clock(idle.since)} a časovač ostane '
              'zastavený.',
          onTap: () => choose(IdleChoice.discard),
        ),
      ],
    );
  }
}
