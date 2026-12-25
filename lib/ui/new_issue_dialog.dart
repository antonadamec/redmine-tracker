import 'package:material_ui/material_ui.dart';

import '../redmine/redmine_client.dart';
import '../services/issue_search.dart';
import 'theme.dart';
import 'widgets.dart';

/// Vytvorenie úlohy. Vlastné polia projektu sa ukážu, až keď ich Redmine
/// vyžaduje, lebo ich typ a hodnoty vidí cez API len administrátor.
class NewIssueDialog extends StatefulWidget {
  const NewIssueDialog({super.key, required this.search});
  final IssueSearch search;
  @override
  State<NewIssueDialog> createState() => _NewIssueDialogState();
}

class _NewIssueDialogState extends State<NewIssueDialog> {
  late final IssueSearch s = widget.search;
  late final app = s.app;
  int? project, tracker, priority, version;
  late int? assignee = app.me?.id;
  final subject = TextEditingController();
  final description = TextEditingController();
  final custom = <int, TextEditingController>{};
  ProjectDetail detail = const ProjectDetail();
  List<String> errors = const [];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final p = s.filter.projectId;
    if (p != null) _setProject(p);
  }

  @override
  void dispose() {
    for (final t in [subject, description, ...custom.values]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _setProject(int id) async {
    project = id;
    try {
      final d = await app.client!.projectDetail(id);
      if (!mounted || project != id) return;
      setState(() {
        detail = d;
        version = null;
        if (!_trackers.any((t) => t.id == tracker)) {
          tracker = _trackers.firstOrNull?.id;
        }
      });
    } on RedmineException catch (e) {
      if (mounted) setState(() => errors = [e.message]);
    }
  }

  List<Named> get _trackers =>
      detail.trackers.isEmpty ? s.trackers : detail.trackers;

  bool _mentions(String error, String name) =>
      name.isNotEmpty && error.toLowerCase().startsWith(name.toLowerCase());

  String? _errorFor(List<String> names) =>
      errors.where((e) => names.any((n) => _mentions(e, n))).firstOrNull;

  Future<void> _save() async {
    if (project == null || subject.text.trim().isEmpty) {
      return setState(
        () => errors = [
          if (project == null) 'Projekt treba vybrať.',
          if (subject.text.trim().isEmpty) 'Predmet nemôže byť prázdny.',
        ],
      );
    }
    setState(() => busy = true);
    try {
      final issue = await app.client!.createIssue({
        'project_id': project,
        'tracker_id': ?tracker,
        'subject': subject.text.trim(),
        'description': description.text,
        'priority_id': ?priority,
        'assigned_to_id': ?assignee,
        'fixed_version_id': ?version,
        if (custom.values.any((t) => t.text.isNotEmpty))
          'custom_fields': [
            for (final f in custom.entries)
              if (f.value.text.isNotEmpty)
                {'id': f.key, 'value': f.value.text.trim()},
          ],
      });
      if (mounted) Navigator.pop(context, issue);
    } on RedmineException catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        errors = switch (e.kind) {
          RedmineErrorKind.validation when e.errors.isNotEmpty => e.errors,
          RedmineErrorKind.uncertain => [
            '${e.message} Úloha mohla vzniknúť, pred opakovaním ju skúste '
                'nájsť v zozname.',
          ],
          _ => [e.message],
        };
        for (final f in detail.customFields) {
          if (_errorFor([f.name]) != null) {
            custom[f.id] ??= TextEditingController();
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    List<(int, String)> options(List<Named> l) => [
      for (final n in l) (n.id, n.name),
    ];
    final r = dialogInner;
    final me = app.me;
    final people = [
      ?me,
      for (final m in detail.members)
        if (m != me) m,
    ];
    final versionError = _errorFor(const ['Cieľová verzia', 'Target version']);
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Expanded(child: a),
        Expanded(child: b),
      ],
    );
    return AppDialog(
      title: 'Nová úloha',
      width: 640,
      actions: [
        const Spacer(),
        dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
        dialogButton(
          busy ? 'Vytváram…' : 'Vytvoriť úlohu',
          kind: Kind.primary,
          onPressed: busy ? null : _save,
        ),
      ],
      children: [
        if (errors.isNotEmpty)
          WarningBox(
            errors.join('\n'),
            title: 'Úloha sa nevytvorila. Vyplnené údaje ostali.',
          ),
        pair(
          AppSelect<int>(
            label: 'Projekt',
            radius: r,
            options: options(s.projects),
            value: project,
            error: _errorFor(const ['Projekt', 'Project']),
            onChanged: (v) => setState(() => _setProject(v)),
          ),
          AppSelect<int>(
            label: 'Tracker',
            radius: r,
            options: options(_trackers),
            value: tracker,
            error: _errorFor(const ['Tracker', 'Fronta', 'Typ']),
            onChanged: (v) => setState(() => tracker = v),
          ),
        ),
        AppField(
          controller: subject,
          label: 'Predmet',
          radius: r,
          error: _errorFor(const ['Predmet', 'Subject']),
        ),
        AppField(
          controller: description,
          label: 'Popis',
          maxLines: 4,
          radius: r,
          error: _errorFor(const ['Popis', 'Description']),
        ),
        pair(
          AppSelect<int?>(
            label: 'Priorita',
            radius: r,
            placeholder: 'Predvolená',
            options: options(s.priorities),
            value: priority,
            error: _errorFor(const ['Priorita', 'Priority']),
            onChanged: (v) => setState(() => priority = v),
          ),
          AppSelect<int?>(
            label: 'Priradené',
            radius: r,
            placeholder: 'Nikto',
            options: [
              (null, 'Nikto'),
              for (final p in people) (p.id, p == me ? 'Ja' : p.name),
            ],
            value: assignee,
            error: _errorFor(const ['Priraden', 'Assignee']),
            onChanged: (v) => setState(() => assignee = v),
          ),
        ),
        if (versionError != null || version != null)
          AppSelect<int?>(
            label: 'Cieľová verzia (povinné v projekte)',
            radius: r,
            options: options(detail.versions),
            value: version,
            error: versionError,
            onChanged: (v) => setState(() => version = v),
          ),
        for (final f in detail.customFields)
          if (custom[f.id] case final t?)
            AppField(
              controller: t,
              label: '${f.name} (povinné v projekte)',
              hint: 'Hodnotu napíšte presne ako v Redmine',
              radius: r,
              error: _errorFor([f.name]),
            ),
        Text(
          'Po vytvorení je úloha hneď v Redmine.',
          style: TextStyle(fontSize: 14, color: context.c.muted),
        ),
      ],
    );
  }
}
