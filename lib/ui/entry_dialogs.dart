import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import '../redmine/redmine_client.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart';
import 'issue_link.dart';
import 'masks.dart';
import 'tape.dart';
import 'theme.dart';
import 'time_fields.dart';
import 'widgets.dart';

/// Výber úlohy: naposledy použité a hľadanie v Redmine.
class IssueField extends StatelessWidget {
  const IssueField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Úloha',
  });
  final IssueRef? value;
  final ValueChanged<IssueRef> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => Labeled(
    label,
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: PickerBox(
            value == null || value!.isNone ? 'Vyberte úlohu' : value!.label,
            muted: value == null || value!.isNone,
            radius: dialogInner,
            onTap: () async {
              final r = await pickIssue(context);
              if (r != null) onChanged(r);
            },
          ),
        ),
        if (value != null && !value!.isNone)
          AppButton.icon(
            Icons.open_in_new_rounded,
            tooltip: 'Otvoriť úlohu v prehliadači',
            height: 42,
            radius: dialogInner,
            onPressed: () => AppScope.read(context).openIssue(value!.id),
          ),
      ],
    ),
  );
}

Future<IssueRef?> pickIssue(BuildContext context) =>
    openDialog<IssueRef>(context, const _IssuePicker());

class _IssuePicker extends StatefulWidget {
  const _IssuePicker();
  @override
  State<_IssuePicker> createState() => _IssuePickerState();
}

class _IssuePickerState extends State<_IssuePicker> {
  final _text = TextEditingController();
  final _debounce = Debouncer();
  List<IssueRef>? _found;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _debounce.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final client = AppScope.read(context).client;
    final text = _text.text.trim();
    if (text.isEmpty || client == null) {
      setState(() => _found = null);
      return;
    }
    setState(() => _loading = true);
    try {
      final page = await client.searchIssues(
        text,
        const IssueFilter(assignee: null),
      );
      if (!mounted || text != _text.text.trim()) return;
      setState(() {
        _found = [for (final i in page.issues) i.ref];
        _error = null;
        _loading = false;
      });
    } on RedmineException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final list =
        _found ?? {...app.recent(12), ...app.favorites}.toList(growable: false);
    return AppDialog(
      title: 'Vybrať úlohu',
      width: 560,
      actions: [
        const Spacer(),
        dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
      ],
      children: [
        AppField(
          controller: _text,
          autofocus: true,
          radius: dialogInner,
          hint: 'Text alebo číslo úlohy, napríklad #4512',
          onChanged: (_) => _debounce.run(_search),
        ),
        if (_error != null) WarningBox(_error!),
        SizedBox(
          height: 300,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
              ? Center(
                  child: Text(
                    _found == null
                        ? 'Zatiaľ ste nepoužili žiadnu úlohu.'
                        : 'Nič sa nenašlo.',
                    style: TextStyle(color: c.muted),
                  ),
                )
              : Material(
                  color: Colors.transparent,
                  child: ListView(
                    children: [
                      for (final i in list)
                        InkWell(
                          borderRadius: BorderRadius.circular(dialogInner),
                          onTap: () => Navigator.pop(context, i),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: IssueLabel(i),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class IssueLabel extends StatelessWidget {
  const IssueLabel(this.issue, {super.key});
  final IssueRef issue;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        issue.subject,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: semi.copyWith(fontSize: 14, height: 1.3),
      ),
      IssueText(
        issue,
        after: issue.project.isEmpty ? '' : ', ${issue.project}',
        maxLines: 1,
        style: TextStyle(fontSize: 13, height: 1.35, color: context.c.muted),
      ),
    ],
  );
}

/// Úprava alebo pridanie záznamu. Od, Do a Trvanie sa dopočítavajú navzájom.
class EntryDialog extends StatefulWidget {
  const EntryDialog({
    super.key,
    this.entry,
    required this.day,
    this.issue,
    this.minutes,
    this.text = '',
  });
  final Entry? entry;

  /// Predvyplnené hodnoty nového záznamu. S dĺžkou sa začína o 8:00.
  final IssueRef? issue;
  final int? minutes;
  final String text;
  final DateTime day;
  @override
  State<EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<EntryDialog> {
  late final AppController app = AppScope.read(context);
  late final Entry? entry = widget.entry;
  late final bool running = entry?.running ?? false;
  IssueRef? issue;
  int? activity;
  late final TextEditingController date, from, to, length, comment;
  String? error;

  @override
  void initState() {
    super.initState();
    final e = entry;
    final now = DateTime.now();
    final start =
        e?.startAt ??
        startOfDay(widget.day).add(
          Duration(
            hours:
                widget.minutes == null &&
                    widget.day == dayOf(now) &&
                    now.hour > 0
                ? now.hour - 1
                : 8,
          ),
        );
    final end = e == null
        ? start.add(Duration(minutes: widget.minutes ?? 60))
        : e.endAt;
    date = TextEditingController(text: fieldDate(start));
    from = TextEditingController(
      text: fieldClock(minuteOfDay(start, dayOf(start))),
    );
    to = TextEditingController(text: end == null ? '' : _endClock(start, end));
    length = TextEditingController(
      text: end == null ? '' : hm(end.difference(start).inMinutes),
    );
    comment = TextEditingController(text: e?.comment ?? widget.text);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final e = entry;
    activity ??= e?.activityId ?? app.defaultActivity?.id;
    issue ??= e == null ? widget.issue : app.issueRef(e.issueId);
  }

  String _endClock(DateTime start, DateTime end) =>
      fieldClock(minuteOfDay(end, dayOf(start)));

  @override
  void dispose() {
    for (final t in [date, from, to, length, comment]) {
      t.dispose();
    }
    super.dispose();
  }

  void _syncLength() {
    final a = parseClock(from.text), b = parseClock(to.text);
    if (a != null && b != null && b != a) length.text = hm(endAfter(a, b) - a);
    setState(() {});
  }

  void _syncEnd() {
    final a = parseClock(from.text), n = parseDuration(length.text);
    if (a != null && n != null && n > 0 && n < 1440) {
      final end = a + n;
      to.text = fieldClock(end > 1440 ? end - 1440 : end);
    }
    setState(() {});
  }

  /// Koniec v minútach od začiatku dňa, po polnoci viac ako 1440.
  int? get _end {
    final a = parseClock(from.text), b = parseClock(to.text);
    return running || a == null || b == null || a == b ? null : endAfter(a, b);
  }

  /// Na čo upozorniť pri písaní a znova pred uložením.
  List<String> get _warnings {
    final day = parseSkDate(date.text), a = parseClock(from.text);
    final end = _end;
    if (day == null || a == null) return const [];
    final minutes = running
        ? DateTime.now().difference(atMinute(day, a)).inMinutes
        : (end ?? a) - a;
    return [
      if (end != null && end > 1440)
        'Záznam prechádza cez polnoc, skončí ${skDate(addDays(day, 1))} '
            'o ${hm(end - 1440)}. Uloží sa ako dva záznamy: '
            '${hm(a)}–24:00 a 0:00–${hm(end - 1440)}.',
      if (minutes > 12 * 60) 'Trvanie ${hm(minutes)} je dlhšie ako 12 hodín.',
    ];
  }

  Future<void> _save() async {
    final day = parseSkDate(date.text), a = parseClock(from.text);
    final b = running ? null : parseClock(to.text);
    final problem = issue == null || (entry == null && issue!.isNone)
        ? 'Vyberte úlohu.'
        : day == null
        ? 'Opravte dátum, napríklad 16. 12. 2026.'
        : a == null || a == 1440 || (!running && b == null)
        ? 'Opravte čas, napríklad 09:55.'
        : !running && b == a
        ? 'Začiatok a koniec sú rovnaké.'
        : null;
    if (problem != null) return setState(() => error = problem);
    setState(() => error = null);
    final warnings = _warnings;
    if (warnings.isNotEmpty && !await _confirmTime(context, warnings)) return;
    // Sekundy bežiaceho časovača sa zachovajú, ak sa začiatok nezmenil.
    final e = entry;
    var start = atMinute(day!, a!);
    if (e != null && truncateToMinute(e.startAt) == start) start = e.startAt;
    final name =
        app.activities.where((x) => x.id == activity).firstOrNull?.name ??
        e?.activityName ??
        '';
    try {
      if (e == null) {
        await app.entries.add(
          issue: issue!,
          start: start,
          end: atMinute(day, endAfter(a, b!)),
          activityId: activity,
          activityName: name,
          comment: comment.text,
        );
      } else {
        await app.entries.update(
          e.id,
          issue: issue!,
          start: start,
          end: running ? null : atMinute(day, endAfter(a, b!)),
          activityId: activity,
          activityName: name,
          comment: comment.text,
        );
        if (running) await app.timer.tick();
      }
      if (mounted) Navigator.pop(context);
    } on UserError catch (x) {
      if (mounted) setState(() => error = x.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final names = {
      for (final a in app.activities) a.id: a.name,
      if (e?.activityId != null && e!.activityName.isNotEmpty)
        e.activityId!: e.activityName,
    };
    return AppDialog(
      title: e == null ? 'Pridať záznam' : 'Upraviť záznam',
      actions: [
        if (e != null)
          dialogButton(
            'Zmazať',
            kind: Kind.danger,
            icon: Icons.delete_outline_rounded,
            onPressed: () async {
              final nav = Navigator.of(context);
              if (await confirmDelete(context, 1) &&
                  context.mounted &&
                  await guard(context, () => app.entries.delete([e.id]))) {
                await app.timer.tick();
                nav.pop();
              }
            },
          ),
        if (e != null && !running)
          dialogButton(
            'Rozdeliť',
            kind: Kind.ghost,
            icon: Icons.vertical_split_outlined,
            onPressed: e.minutesAt(DateTime.now()) < 2
                ? null
                : () {
                    final nav = Navigator.of(context)..pop();
                    openDialog<void>(nav.context, SplitDialog(entry: e));
                  },
          ),
        const Spacer(),
        dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
        dialogButton('Uložiť', kind: Kind.primary, onPressed: _save),
      ],
      children: [
        if (error != null) WarningBox(error!),
        IssueField(value: issue, onChanged: (v) => setState(() => issue = v)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              flex: 4,
              child: DateField(
                controller: date,
                radius: dialogInner,
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              flex: 3,
              child: ClockField(
                controller: from,
                label: 'Od',
                radius: dialogInner,
                onChanged: (_) => running ? setState(() {}) : _syncEnd(),
              ),
            ),
            if (!running) ...[
              Expanded(
                flex: 3,
                child: ClockField(
                  controller: to,
                  label: (_end ?? 0) > 1440 ? 'Do (ďalší deň)' : 'Do',
                  after: () => parseClock(from.text),
                  overnight: true,
                  radius: dialogInner,
                  onChanged: (_) => _syncLength(),
                ),
              ),
              Expanded(
                flex: 3,
                child: LengthField(
                  controller: length,
                  radius: dialogInner,
                  onChanged: (_) => _syncEnd(),
                ),
              ),
            ],
          ],
        ),
        for (final w in _warnings) TimeWarning(w),
        AppSelect<int>(
          label: 'Aktivita',
          radius: dialogInner,
          placeholder: names.isEmpty
              ? 'Aktivity sa načítajú po pripojení na Redmine'
              : 'Vyberte aktivitu',
          options: [for (final a in names.entries) (a.key, a.value)],
          value: activity,
          onChanged: (v) => setState(() => activity = v),
        ),
        AppField(
          controller: comment,
          label: 'Komentár',
          maxLines: 3,
          radius: dialogInner,
        ),
        Text(
          running
              ? 'Časovač beží ďalej. Záznam ešte nie je v Redmine.'
              : 'Zmena trvania posunie čas Do. Záznam ešte nie je v Redmine.',
          style: TextStyle(fontSize: 14, color: context.c.muted),
        ),
      ],
    );
  }
}

/// Nenápadné upozornenie, ktoré ešte nie je chyba.
class TimeWarning extends StatelessWidget {
  const TimeWarning(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: c.warning,
            ),
          ),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 14, color: c.warning)),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirmTime(BuildContext context, List<String> warnings) async =>
    await openDialog<bool>(
      context,
      Builder(
        builder: (context) => AppDialog(
          title: 'Uložiť tento čas?',
          width: 480,
          actions: [
            const Spacer(),
            dialogButton(
              'Späť na úpravy',
              onPressed: () => Navigator.pop(context, false),
            ),
            dialogButton(
              'Áno, uložiť',
              kind: Kind.primary,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
          children: [for (final w in warnings) TimeWarning(w)],
        ),
      ),
    ) ??
    false;

Future<bool> confirmDelete(BuildContext context, int count) async =>
    await openDialog<bool>(
      context,
      Builder(
        builder: (context) => AppDialog(
          title: 'Zmazať ${entriesCount(count)}?',
          width: 440,
          actions: [
            const Spacer(),
            dialogButton(
              'Zrušiť',
              onPressed: () => Navigator.pop(context, false),
            ),
            dialogButton(
              'Zmazať',
              icon: Icons.delete_outline_rounded,
              kind: Kind.danger,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
          children: const [
            Text('Záznamy ešte nie sú v Redmine, nedajú sa obnoviť.'),
          ],
        ),
      ),
    ) ??
    false;

class SplitDialog extends StatefulWidget {
  const SplitDialog({super.key, required this.entry});
  final Entry entry;
  @override
  State<SplitDialog> createState() => _SplitDialogState();
}

class _SplitDialogState extends State<SplitDialog> {
  late final AppController app = AppScope.read(context);
  late final Entry e = widget.entry;
  late final int a = minuteOfDay(e.startAt, e.day);
  late final int b = minuteOfDay(e.endAt!, e.day);
  late int cut = a + (b - a) ~/ 2;
  late final at = TextEditingController(text: fieldClock(cut));
  late final comments = [
    TextEditingController(text: e.comment),
    TextEditingController(text: e.comment),
  ];
  late final issues = [app.issueRef(e.issueId), app.issueRef(e.issueId)];
  String? error;

  @override
  void dispose() {
    at.dispose();
    for (final t in comments) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final minute = parseClock(at.text);
    if (minute == null) {
      return setState(() => error = 'Čas napíšte v tvare 10:45.');
    }
    try {
      await app.entries.split(
        e.id,
        atMinute(e.day, minute),
        first: (issues[0], comments[0].text),
        second: (issues[1], comments[1].text),
      );
      if (mounted) Navigator.pop(context);
    } on UserError catch (x) {
      setState(() => error = x.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget half(int i, int from, int to) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${hm(from)}–${hm(to)}',
                  style: numeric.copyWith(color: context.c.muted),
                ),
              ),
              Text(hm(to - from), style: display(24)),
            ],
          ),
          IssueField(
            value: issues[i],
            onChanged: (v) => setState(() => issues[i] = v),
          ),
          AppField(
            controller: comments[i],
            label: 'Komentár',
            radius: dialogInner,
          ),
        ],
      ),
    );
    return AppDialog(
      title: 'Rozdeliť záznam ${hm(a)}–${hm(b)}',
      width: 640,
      actions: [
        const Spacer(),
        dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
        dialogButton(
          'Rozdeliť na 2 záznamy',
          kind: Kind.primary,
          onPressed: _save,
        ),
      ],
      children: [
        if (error != null) WarningBox(error!),
        DayTape(
          height: 52,
          hours: (a ~/ 60, (b / 60).ceil()),
          segments: [
            TapeSegment(a, cut, TapeStyle.draft, hm(cut - a)),
            TapeSegment(cut, b, TapeStyle.draft, hm(b - cut)),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 160,
            child: ClockField(
              controller: at,
              label: 'Rozdeliť o',
              radius: dialogInner,
              onChanged: (v) {
                final m = parseClock(v);
                if (m != null && m > a && m < b) setState(() => cut = m);
              },
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [half(0, a, cut), half(1, cut, b)],
        ),
      ],
    );
  }
}

/// Povinné potvrdenie pred odoslaním. Vráti true po kliknutí na odoslanie.
class SubmitDialog extends StatelessWidget {
  const SubmitDialog({super.key, required this.rows});
  final List<DayRow> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final minutes = rows.fold(0, (s, r) => s + r.minutes);
    final hours = rows.fold(0.0, (s, r) => s + redmineHours(r.minutes));
    final missing = rows
        .where((r) => r.entry!.activityId == null || r.issue.isNone)
        .length;
    return AppDialog(
      title: 'Odoslať ${entriesCount(rows.length)} do Redmine?',
      width: 560,
      actions: [
        const Spacer(),
        dialogButton(
          'Späť na úpravy',
          onPressed: () => Navigator.pop(context, false),
        ),
        dialogButton(
          'Odoslať a uzamknúť ${hm(minutes)} h',
          kind: Kind.primary,
          onPressed: missing > 0 ? null : () => Navigator.pop(context, true),
        ),
      ],
      children: [
        if (missing > 0)
          WarningBox(
            'Chýba úloha alebo aktivita: ${entriesCount(missing)}. '
            'Redmine ich vyžaduje, doplňte ich cez Upraviť.',
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(dialogInner),
          ),
          child: Column(
            children: [
              for (final (i, r) in rows.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(top: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    spacing: 14,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IssueText(
                              r.issue,
                              style: semi.copyWith(fontSize: 14),
                            ),
                            Text(
                              [
                                skDate(r.day),
                                '${clock(r.entry!.startAt)}–${clock(r.entry!.endAt!)}',
                                r.activity.isEmpty
                                    ? 'bez aktivity'
                                    : r.activity,
                              ].join(', '),
                              style: TextStyle(fontSize: 13, color: c.muted),
                            ),
                            if (r.comment.isNotEmpty)
                              Text(
                                r.comment,
                                style: TextStyle(fontSize: 13, color: c.muted),
                              ),
                          ],
                        ),
                      ),
                      Text(hm(r.minutes), style: bold.merge(numeric)),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.ink, width: 2)),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    const Expanded(child: Text('Spolu', style: semi)),
                    Text(
                      '${decimalHours(hours)} h v Redmine',
                      style: TextStyle(fontSize: 14, color: c.muted),
                    ),
                    Text(hm(minutes), style: display(28)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(dialogInner),
            border: Border.all(color: c.warning, width: 2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Icon(Icons.lock_outline_rounded, color: c.warning, size: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Po odoslaní sa už nedajú upraviť ani zmazať',
                      style: bold,
                    ),
                    Text(
                      'Skontrolujte úlohy, časy a aktivity. Bežiaci časovač '
                      'sa neodosiela.',
                      style: TextStyle(fontSize: 14, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DuplicateDialog extends StatelessWidget {
  const DuplicateDialog({super.key, required this.row});
  final DayRow row;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final c = context.c;
    final e = row.entry!, r = row.remote!;
    final mine = e.minutesAt(DateTime.now());
    Widget box(String title, int minutes, String comment, IconData icon) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(dialogInner),
              border: Border.all(color: c.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Icon(icon, size: 18, color: c.muted),
                    Expanded(child: Text(title, style: semi)),
                    Text(hm(minutes), style: display(24)),
                  ],
                ),
                IssueText(row.issue, style: const TextStyle(fontSize: 14)),
                Text(
                  comment.isEmpty ? 'Bez komentára' : comment,
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),
              ],
            ),
          ),
        );
    Future<void> choose(Future<void> Function() f) async {
      final nav = Navigator.of(context);
      if (await guard(context, f)) nav.pop();
    }

    return AppDialog(
      title: 'Je to ten istý čas?',
      actions: [
        const Spacer(),
        dialogButton(
          'Rozhodnúť neskôr',
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        Text(
          'Rovnaká úloha, deň aj aktivita a skoro rovnaké trvanie. Kým sa '
          'nerozhodnete, ráta sa raz a záznam z appky sa neodošle.',
          style: TextStyle(color: c.muted),
        ),
        IntrinsicHeight(
          child: Row(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              box(
                'V appke ${clock(e.startAt)}–${clock(e.endAt!)}',
                mine,
                e.comment,
                Icons.edit_outlined,
              ),
              box(
                'Z Redmine, ID ${r.id}',
                r.minutes,
                row.remoteComment,
                Icons.lock_outline_rounded,
              ),
            ],
          ),
        ),
        ChoiceTile(
          primary: true,
          title: 'Áno, je to ten istý čas',
          text:
              'Záznam z appky sa spáruje so záznamom ${r.id} a uzamkne. '
              'Ráta sa ${hm(r.minutes)}.',
          onTap: () => choose(() => app.entries.linkToRemote(e.id, r.id)),
        ),
        ChoiceTile(
          title: 'Nie, sú to dva záznamy',
          text:
              'Rátajú sa oba, spolu ${hm(mine + r.minutes)}. '
              'Záznam z appky sa bude dať odoslať.',
          onTap: () => choose(() => app.entries.markSeparate(e.id, r.id)),
        ),
      ],
    );
  }
}
