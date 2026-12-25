import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../domain/models.dart';
import '../export/csv.dart';
import '../export/pdf.dart';
import '../export/report.dart';
import '../export/xlsx.dart';
import '../services/app_controller.dart';
import 'entry_dialogs.dart';
import 'overview_screen.dart';
import 'theme.dart';
import 'widgets.dart';

enum _Format {
  pdf('PDF', 'pdf', 'application/pdf', Icons.picture_as_pdf_outlined),
  xlsx(
    'Excel',
    'xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    Icons.table_chart_outlined,
  ),
  csv('CSV', 'csv', 'text/csv', Icons.notes_rounded);

  const _Format(this.label, this.extension, this.mimeType, this.icon);
  final String label, extension, mimeType;
  final IconData icon;

  Future<Uint8List> write(MonthReport r) async => switch (this) {
    pdf => await writePdf(r),
    xlsx => writeXlsx(r),
    csv => writeCsv(r),
  };
}

/// Export jedného mesiaca do PDF, Excelu a CSV.
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key, required this.filter});
  final ExportFilter filter;
  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  late final AppController app = AppScope.read(context);
  ExportFilter get filter => widget.filter;
  DateTime get month => filter.month ?? monthOf(app.today);

  /// Vybraný mesiac sa pred exportom ešte len má načítať z Redmine.
  bool _stale = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    app.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    app.removeListener(_load);
    super.dispose();
  }

  /// Aj starší mesiac sa načíta nanovo, v Redmine ho mohol niekto zmeniť.
  void _load() {
    if (!mounted || !_stale || !app.connected || app.syncing) return;
    _stale = false;
    unawaited(app.refresh(month));
  }

  void _move(int n) {
    final next = addMonths(month, n);
    setState(() {
      filter.month = next == monthOf(app.today) ? null : next;
      _stale = true;
    });
    _load();
  }

  Future<void> _save(_Format format, MonthReport report) async {
    setState(() => _saving = true);
    await guard(context, () async {
      final name = await app.desktop.saveFile(
        'vykaz-${isoDay(month).substring(0, 7)}.${format.extension}',
        format.mimeType,
        await format.write(report),
      );
      if (name != null) app.notice.value = 'Uložené: $name';
    });
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _pick() async {
    final all = filter.all;
    final result = await openDialog<Set<IssueRef>>(
      context,
      _IssuesDialog(
        title: all ? 'Vynechať úlohy' : 'Pridať úlohy',
        // Ponúka len úlohy, na ktorých v mesiaci je čas.
        options: MonthReport.of(app, month, ExportFilter()).byIssue,
        selected: all ? filter.excluded : filter.selected,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => all ? filter.excluded = result : filter.selected = result);
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final report = MonthReport.of(app, month, filter);
    final loading = app.connected && (_stale || app.syncing);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      children: [
        Row(
          spacing: 8,
          children: [
            Text(
              'Výkaz za ${months[month.month - 1].toLowerCase()} '
              '${month.year}',
              style: display(26),
            ),
            AppButton.icon(
              Icons.chevron_left_rounded,
              tooltip: 'Predošlý mesiac',
              onPressed: () => _move(-1),
            ),
            AppButton.icon(
              Icons.chevron_right_rounded,
              tooltip: 'Nasledujúci mesiac',
              onPressed: () => _move(1),
            ),
            const Spacer(),
            Text(
              'Uložiť ako',
              style: TextStyle(fontSize: 14, color: context.c.muted),
            ),
            for (final f in _Format.values)
              AppButton(
                f.label,
                icon: f.icon,
                kind: Kind.primary,
                onPressed: loading || _saving || report.rows.isEmpty
                    ? null
                    : () => _save(f, report),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            SizedBox(width: 380, child: _options()),
            Expanded(child: _preview(report, loading)),
          ],
        ),
      ],
    );
  }

  Widget _options() {
    final c = context.c;
    final all = filter.all;
    final issues = all ? filter.excluded : filter.selected;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Labeled(
            'Úlohy',
            child: Segmented<bool>(
              expand: true,
              options: const {true: 'Všetky', false: 'Len vybrané'},
              value: all,
              onChanged: (v) => setState(() => filter.all = v),
            ),
          ),
          Labeled(
            all ? 'Okrem' : 'Vybrané úlohy',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                for (final i in issues)
                  Row(
                    spacing: 4,
                    children: [
                      Expanded(child: IssueLabel(i)),
                      AppButton.icon(
                        Icons.close_rounded,
                        tooltip: 'Odobrať zo zoznamu',
                        onPressed: () => setState(() => issues.remove(i)),
                      ),
                    ],
                  ),
                AppButton(
                  'Pridať úlohu',
                  icon: Icons.add_rounded,
                  onPressed: _pick,
                ),
              ],
            ),
          ),
          Text(
            'Záznamy z appky aj z Redmine, každý raz. Pri každom je napísané, '
            'či už je odoslaný.',
            style: TextStyle(fontSize: 13, height: 1.35, color: c.muted),
          ),
        ],
      ),
    );
  }

  Widget _preview(MonthReport report, bool loading) {
    final c = context.c;
    final synced = app.syncedAt(month);
    final skipped = [
      if (report.running) 'bežiaci časovač',
      if (report.duplicates > 0)
        plural(
          report.duplicates,
          'možná duplicita',
          'možné duplicity',
          'možných duplicít',
        ),
      if (report.missing > 0)
        '${entriesCount(report.missing)} zmazané v Redmine',
    ];
    final muted = TextStyle(fontSize: 14, color: c.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (!loading && synced == null)
          WarningBox(
            'Tento mesiac sa z Redmine nenačítal. Výkaz obsahuje len čas '
            'z appky v tomto ${app.here}.',
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Totals([...report.source]),
                    Text(
                      [
                        entriesCount(report.rows.length),
                        if (loading)
                          'načítava sa z Redmine…'
                        else if (synced != null)
                          'z Redmine načítané ${skDate(synced)} '
                              'o ${clock(synced)}',
                      ].join(', '),
                      style: muted,
                    ),
                    if (skipped.isNotEmpty)
                      Text('Vynechané: ${skipped.join(', ')}.', style: muted),
                  ],
                ),
              ),
              if (report.rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Text(
                    !filter.all && filter.selected.isEmpty
                        ? 'Pridajte aspoň jednu úlohu.'
                        : 'Tomuto výberu nezodpovedá žiadny čas.',
                  ),
                ),
              for (final t in report.byIssue)
                Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.line)),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 9,
                  ),
                  child: Row(
                    spacing: 16,
                    children: [
                      Expanded(child: IssueLabel(t.issue)),
                      Text(
                        hm(t.minutes),
                        style: semi.merge(numeric).copyWith(fontSize: 15),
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

/// Výber viacerých úloh naraz.
class _IssuesDialog extends StatefulWidget {
  const _IssuesDialog({
    required this.title,
    required this.options,
    required this.selected,
  });
  final String title;
  final List<IssueTotal> options;
  final Set<IssueRef> selected;
  @override
  State<_IssuesDialog> createState() => _IssuesDialogState();
}

class _IssuesDialogState extends State<_IssuesDialog> {
  final _text = TextEditingController();
  late final _selected = {...widget.selected};

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = _text.text.trim().toLowerCase();
    final shown = [
      for (final o in widget.options)
        if ('${o.issue.label} ${o.issue.project}'.toLowerCase().contains(text))
          o,
    ];
    return AppDialog(
      title: widget.title,
      width: 560,
      actions: [
        const Spacer(),
        dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
        dialogButton(
          'Použiť výber',
          kind: Kind.primary,
          onPressed: () => Navigator.pop(context, _selected),
        ),
      ],
      children: [
        AppField(
          controller: _text,
          autofocus: true,
          radius: dialogInner,
          hint: 'Text alebo číslo úlohy',
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(
          height: 320,
          child: shown.isEmpty
              ? Center(
                  child: Text(
                    widget.options.isEmpty
                        ? 'V tomto mesiaci nie je žiadny čas.'
                        : 'Medzi úlohami tohto mesiaca sa nič nenašlo.',
                    style: TextStyle(color: c.muted),
                  ),
                )
              : Material(
                  color: Colors.transparent,
                  child: ListView(
                    children: [
                      for (final o in shown)
                        CheckboxListTile(
                          value: _selected.contains(o.issue),
                          onChanged: (on) => setState(
                            () => on!
                                ? _selected.add(o.issue)
                                : _selected.remove(o.issue),
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(dialogInner),
                          ),
                          title: IssueLabel(o.issue),
                          secondary: Text(
                            hm(o.minutes),
                            style: numeric.copyWith(fontSize: 14),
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
