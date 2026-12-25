import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../domain/models.dart';
import '../redmine/redmine_client.dart';
import '../services/app_controller.dart';
import '../services/issue_search.dart';
import 'entry_dialogs.dart';
import 'new_issue_dialog.dart';
import 'theme.dart';
import 'widgets.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.search, required this.onSetup});
  final IssueSearch search;

  /// Otvorí nastavenia pripojenia.
  final VoidCallback onSetup;
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final IssueSearch s = widget.search;
  late final text = TextEditingController(text: s.text);
  final _debounce = Debouncer();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => s.open());
  }

  @override
  void dispose() {
    _debounce.cancel();
    text.dispose();
    super.dispose();
  }

  void _run() {
    s.text = text.text;
    s.search();
  }

  Widget _filter<T>({
    required String label,
    required String all,
    required List<(T?, String)> options,
    required T? value,
    required void Function(T?) onChanged,
    bool active = false,
    String? text,
    Future<void> Function(BuildContext context)? open,
  }) {
    final c = context.c;
    final current =
        text ??
        options.where((o) => o.$1 == value).firstOrNull?.$2 ??
        (value == null ? all : '…');
    return Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          if (open != null) return open(context);
          final r = await pick<T?>(context, options, selected: value);
          if (r != null) onChanged(r.$1);
        },
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          backgroundColor: active ? c.selected : c.card,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.only(left: 12, right: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(color: active ? c.primary : c.field),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: c.muted,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                current,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: semi.copyWith(fontSize: 14),
              ),
            ),
            const Icon(Icons.expand_more_rounded, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    final f = s.filter;
    List<(int?, String)> named(List<Named> list) => [
      (null, 'Všetky'),
      for (final n in list) (n.id, n.name),
    ];
    final statuses = [
      ('open', 'Otvorené'),
      ('closed', 'Zatvorené'),
      ('*', 'Všetky'),
      for (final n in s.statuses) ('${n.id}', n.name),
    ];
    final chosen = f.status.split('|').toSet();
    final chosenNames = [
      for (final (id, name) in statuses)
        if (chosen.contains(id)) name,
    ];
    void set({
      Object? project = _keep,
      Object? tracker = _keep,
      Object? priority = _keep,
      Object? assignee = _keep,
      String? status,
    }) => s.setFilter(
      IssueFilter(
        projectId: project == _keep ? f.projectId : project as int?,
        trackerId: tracker == _keep ? f.trackerId : tracker as int?,
        priorityId: priority == _keep ? f.priorityId : priority as int?,
        assignee: assignee == _keep ? f.assignee : assignee as String?,
        status: status ?? f.status,
      ),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _filter<int>(
          label: 'Projekt',
          all: 'Všetky',
          options: named(s.projects),
          value: f.projectId,
          active: f.projectId != null,
          onChanged: (v) => set(project: v),
        ),
        _filter<int>(
          label: 'Tracker',
          all: 'Všetky',
          options: named(s.trackers),
          value: f.trackerId,
          active: f.trackerId != null,
          onChanged: (v) => set(tracker: v),
        ),
        _filter<String>(
          label: 'Stav',
          all: 'Otvorené',
          options: statuses,
          value: f.status,
          text: chosenNames.isEmpty ? '…' : chosenNames.join(', '),
          active: f.status != '*',
          onChanged: (_) {},
          open: (context) => pickMany<String>(
            context,
            statuses,
            selected: chosen,
            multiple: (v) => !IssueFilter.statusGroups.contains(v),
            onTap: (v) {
              final next = s.filter.toggleStatus(v);
              set(status: next);
              return next.split('|').toSet();
            },
          ),
        ),
        _filter<int>(
          label: 'Priorita',
          all: 'Všetky',
          options: named(s.priorities),
          value: f.priorityId,
          active: f.priorityId != null,
          onChanged: (v) => set(priority: v),
        ),
        _filter<String>(
          label: 'Priradené',
          all: 'Všetci',
          options: [
            ('me', 'Ja'),
            (null, 'Všetci'),
            ('!*', 'Nikto'),
            for (final n in s.members)
              if (n.id != s.app.me?.id) ('${n.id}', n.name),
          ],
          value: f.assignee,
          active: f.assignee != null,
          onChanged: (v) => set(assignee: v),
        ),
        AppButton(
          'Predvolené filtre',
          kind: Kind.ghost,
          height: 36,
          onPressed: () => s.setFilter(const IssueFilter()),
        ),
      ],
    );
  }

  static const _keep = Object();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          Row(
            spacing: 12,
            children: [
              Text('Úlohy', style: display(26)),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: text,
                  onChanged: (_) => _debounce.run(_run),
                  onSubmitted: (_) {
                    _debounce.cancel();
                    _run();
                  },
                  style: const TextStyle(fontSize: 15, height: 1.2),
                  decoration: fieldDecoration(
                    context,
                    radius: 10,
                    hint: 'Hľadať text alebo číslo úlohy, napríklad #4512',
                    suffix: text.text.isEmpty
                        ? null
                        : AppButton.icon(
                            Icons.close_rounded,
                            tooltip: 'Vymazať hľadanie',
                            onPressed: () {
                              text.clear();
                              _run();
                            },
                          ),
                  ).copyWith(prefixIcon: const Icon(Icons.search_rounded)),
                ),
              ),
              AppButton(
                'Nová úloha',
                kind: Kind.primary,
                icon: Icons.add_rounded,
                height: 44,
                radius: 10,
                onPressed: app.connected
                    ? () async {
                        final issue = await openDialog<RedmineIssue>(
                          context,
                          NewIssueDialog(search: s),
                        );
                        if (issue == null) return;
                        app.noticeIssue = issue.id;
                        app.notice.value =
                            'Úloha #${issue.id} je v Redmine vytvorená.';
                        await app.db.rememberIssue(issue.ref);
                        await s.search();
                      }
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (app.connected) _filters(),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(child: _results(app, c)),
              SizedBox(width: 300, child: _side(app)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _results(AppController app, AppColors c) {
    if (!app.connected) {
      return AppCard(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Text('Pripojte appku na Redmine', style: display(20)),
            Text(
              app.workplace == null
                  ? 'Zadajte adresu a svoj API kľúč. Potom tu uvidíte svoje '
                        'úlohy.'
                  : app.settings.url.isEmpty
                  ? 'Správca firmy ešte nenastavil adresu Redmine. Čas môžete '
                        'merať už teraz a úlohu doplniť neskôr.'
                  : 'Zadajte svoj API kľúč. Potom tu uvidíte svoje úlohy. Čas '
                        'môžete merať už teraz a úlohu doplniť neskôr.',
              style: TextStyle(color: c.muted),
            ),
            AppButton(
              'Otvoriť nastavenia',
              kind: Kind.primary,
              onPressed: widget.onSetup,
            ),
          ],
        ),
      );
    }
    if (s.error != null) {
      return WarningBox(
        s.error!,
        title: 'Úlohy sa nenačítali',
        action: AppButton('Skúsiť znova', onPressed: s.search),
      );
    }
    final today = <int, int>{};
    for (final r in app.rowsFor(app.today).where(AppController.counted)) {
      today[r.issue.id] = (today[r.issue.id] ?? 0) + r.minutes;
    }
    Widget head(String t, [TextAlign a = TextAlign.start]) => Text(
      t,
      textAlign: a,
      style: semi.copyWith(fontSize: 13, color: c.muted),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        AppCard(
          child: Column(
            children: [
              SizedBox(
                height: 34,
                child: _cells([
                  const SizedBox(),
                  head('Úloha'),
                  head('Tracker'),
                  head('Stav'),
                  head('Priorita'),
                  head('Dnes', TextAlign.end),
                  const SizedBox(),
                ]),
              ),
              if (s.loading) const LinearProgressIndicator(minHeight: 2),
              for (final i in s.issues) _row(app, i, today[i.id] ?? 0),
              if (s.issues.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    s.loading
                        ? 'Načítavam úlohy…'
                        : s.nextOffset != null
                        ? 'V tejto časti výsledkov filtrom nič nevyhovuje.'
                        : 'Nič sa nenašlo. Skúste iný text alebo filtre.',
                    style: TextStyle(color: c.muted),
                  ),
                ),
            ],
          ),
        ),
        if (s.nextOffset != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              'Načítať ďalšie',
              onPressed: s.loading ? null : () => s.search(more: true),
            ),
          ),
      ],
    );
  }

  Widget _cells(List<Widget> cells) => Padding(
    padding: const EdgeInsets.only(left: 12, right: 12),
    child: Row(
      children: [
        SizedBox(width: 44, child: cells[0]),
        Expanded(flex: 10, child: cells[1]),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: cells[2]),
        const SizedBox(width: 12),
        Expanded(flex: 4, child: cells[3]),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: cells[4]),
        SizedBox(width: 48, child: cells[5]),
        const SizedBox(width: 12),
        cells[6] is SizedBox
            ? const SizedBox(width: 36)
            : SizedBox(width: 36, child: cells[6]),
      ],
    ),
  );

  Widget _row(AppController app, RedmineIssue i, int minutes) {
    final c = context.c;
    final running = app.timer.running?.issueId == i.id;
    Widget cell(String t) => Text(
      t,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 14, height: 1.25),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: running ? c.selected : null,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: _cells([
        FavoriteButton(i.ref),
        IssueLabel(i.ref),
        cell(i.tracker),
        cell(i.status),
        cell(i.priority),
        Text(
          minutes == 0 ? '' : hm(minutes),
          textAlign: TextAlign.end,
          style: numeric.copyWith(fontSize: 14),
        ),
        PlayButton(i.ref),
      ]),
    );
  }

  Widget _side(AppController app) {
    final c = context.c;
    Widget list(String title, List<IssueRef> issues, String empty) => AppCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
            child: Text(
              title,
              style: semi.copyWith(fontSize: 14, color: c.muted),
            ),
          ),
          if (issues.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: Text(empty, style: const TextStyle(fontSize: 14)),
            ),
          for (final i in issues) QuickIssue(i),
        ],
      ),
    );
    final favorites = app.favorites;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        list('Obľúbené', favorites, 'Pridáte ich hviezdičkou pri úlohe.'),
        list(
          'Naposledy použité',
          [
            for (final i in app.recent(10))
              if (!favorites.contains(i)) i,
          ].take(5).toList(),
          'Tu budú úlohy, na ktorých ste merali čas.',
        ),
        if (app.timer.running == null)
          AppButton(
            'Spustiť časovač bez úlohy',
            icon: Icons.play_arrow_rounded,
            onPressed: () => app.startIssue(IssueRef.none),
          ),
      ],
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.issue, {super.key});
  final IssueRef issue;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final on = app.isFavorite(issue.id);
    return Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        tooltip: on ? 'Odobrať z obľúbených' : 'Pridať k obľúbeným',
        iconSize: 20,
        color: on ? context.c.primary : context.c.field,
        icon: Icon(on ? Icons.star_rounded : Icons.star_outline_rounded),
        onPressed: () => app.toggleFavorite(issue),
      ),
    );
  }
}

/// Spustí časovač na úlohe, alebo ho zastaví, ak na nej beží.
class PlayButton extends StatelessWidget {
  const PlayButton(this.issue, {super.key, this.radius = 8});
  final IssueRef issue;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final on = app.timer.running?.issueId == issue.id;
    return AppButton.icon(
      on ? Icons.stop_rounded : Icons.play_arrow_rounded,
      tooltip: on ? 'Zastaviť' : 'Spustiť časovač',
      kind: on ? Kind.running : Kind.outline,
      radius: radius,
      onPressed: () => on ? app.stop() : app.startIssue(issue),
    );
  }
}

class QuickIssue extends StatelessWidget {
  const QuickIssue(this.issue, {super.key});
  final IssueRef issue;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final radius = innerRadius(cardRadius, 8, 1);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: app.timer.running?.issueId == issue.id
            ? context.c.selected
            : null,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(child: IssueLabel(issue)),
          PlayButton(issue, radius: innerRadius(radius, 6)),
        ],
      ),
    );
  }
}
