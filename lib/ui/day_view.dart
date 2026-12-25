import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../data/database.dart';
import '../domain/models.dart';
import '../services/app_controller.dart';
import '../services/submit_service.dart';
import 'absence_dialog.dart';
import 'entry_dialogs.dart';
import 'issue_link.dart';
import 'overview_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class DayView extends StatefulWidget {
  const DayView({super.key, required this.day});
  final DateTime day;
  @override
  State<DayView> createState() => _DayViewState();
}

class _DayViewState extends State<DayView> {
  final selected = <int>{};
  SubmitResult? result;
  bool sending = false;

  Future<void> _submit(List<DayRow> rows) async {
    final app = AppScope.read(context);
    final ok = await openDialog<bool>(context, SubmitDialog(rows: rows));
    if (ok != true || !mounted) return;
    setState(() {
      sending = true;
      result = null;
    });
    await guard(context, () async {
      final r = await app.submit([for (final r in rows) r.entry!.id]);
      if (!mounted) return;
      selected.clear();
      result = r.ok ? null : r;
      if (r.ok) {
        app.notice.value = 'Odoslané do Redmine: ${entriesCount(r.sent)}.';
      }
    });
    if (mounted) setState(() => sending = false);
  }

  String _resultText(SubmitResult r) => [
    'Odoslané ${r.sent} z ${r.total}.',
    if (r.rejected > 0)
      '${entriesCount(r.rejected)}: Redmine odmietol, dôvod je pri zázname.',
    if (r.verifying > 0)
      '${entriesCount(r.verifying)}: overuje sa, či v Redmine vznikol.',
    if (r.duplicates > 0)
      '${entriesCount(r.duplicates)}: možno už v Redmine je, rozhodnite.',
  ].join(' ');

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final rows = app.rowsFor(widget.day);
    final open = [
      for (final r in rows)
        if (!r.locked) r,
    ];
    final locked = [
      for (final r in rows)
        if (r.locked) r,
    ];
    selected.retainAll([
      for (final r in open)
        if (r.selectable) r.entry!.id,
    ]);
    final chosen = [
      for (final r in open)
        if (selected.contains(r.entry!.id)) r,
    ];
    final selectable = [
      for (final r in open)
        if (r.selectable) r.entry!.id,
    ];
    final balance = app.dayBalance(widget.day);
    final absences = [
      for (final a in app.absences)
        if (a.day == widget.day) a,
    ];
    final isToday = widget.day == app.today;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          children: [
            Expanded(child: Totals(rows)),
            Text.rich(
              TextSpan(
                style: numeric.copyWith(fontSize: 14, color: c.muted),
                children: [
                  if (balance.holiday != null)
                    TextSpan(text: '${balance.holiday}. '),
                  if (balance.fund == 0)
                    const TextSpan(text: 'Voľný deň')
                  else ...[
                    const TextSpan(text: 'Z fondu '),
                    _strong(hm(balance.fund)),
                    if (isToday) ...[
                      const TextSpan(text: ' zostáva '),
                      _strong(hm(balance.remaining)),
                      if (app.timer.running != null && balance.remaining > 0)
                        TextSpan(
                          children: [
                            const TextSpan(text: ', hotovo o '),
                            _strong(
                              clock(
                                app.now().add(
                                  Duration(minutes: balance.remaining),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ],
                  if (!isToday && !widget.day.isAfter(app.today)) ...[
                    const TextSpan(text: ', zostatok '),
                    TextSpan(
                      text: signedHm(balance.balance),
                      style: bold.copyWith(color: c.balance(balance.balance)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (absences.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in absences)
                AppButton(
                  '${app.absencePart(a).name} '
                  '${a.minutes == null ? 'celý deň' : hm(a.minutes!)}',
                  icon: Icons.event_busy_outlined,
                  height: 34,
                  onPressed: () => openDialog<void>(
                    context,
                    AbsenceDialog(day: widget.day, absence: a),
                  ),
                ),
            ],
          ),
        if (result != null)
          WarningBox(
            _resultText(result!),
            action: AppButton.icon(
              Icons.close_rounded,
              tooltip: 'Zavrieť',
              onPressed: () => setState(() => result = null),
            ),
          ),
        if (rows.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(28),
            child: Text(
              'Za tento deň tu nie je žiadny čas. Spustite časovač na niektorej '
              'úlohe alebo pridajte záznam ručne.',
              style: TextStyle(color: c.muted),
            ),
          ),
        if (open.isNotEmpty)
          _Group(
            action: selectable.isEmpty || sending
                ? null
                : () => _submit([
                    for (final r in open)
                      if (r.selectable) r,
                  ]),
            title: 'Dá sa upraviť',
            icon: Icons.edit_outlined,
            rows: open,
            selected: selected,
            allSelected:
                selectable.isNotEmpty && chosen.length == selectable.length,
            onSelectAll: selectable.isEmpty
                ? null
                : (v) => setState(() {
                    selected.clear();
                    if (v) selected.addAll(selectable);
                  }),
            onSelect: (id, v) =>
                setState(() => v ? selected.add(id) : selected.remove(id)),
          ),
        if (sending)
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 12,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const Text('Odosielam do Redmine…', style: semi),
              ],
            ),
          )
        else if (chosen.isNotEmpty)
          _SelectionBar(rows: chosen, onSubmit: () => _submit(chosen)),
        if (locked.isNotEmpty)
          _Group(
            title: 'V Redmine, už sa nedá upraviť',
            icon: Icons.lock_outline_rounded,
            rows: locked,
          ),
      ],
    );
  }

  TextSpan _strong(String s) => TextSpan(
    text: s,
    style: bold.copyWith(color: context.c.ink),
  );
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.rows, required this.onSubmit});
  final List<DayRow> rows;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final c = context.c;
    final radius = innerRadius(cardRadius, 8, 1);
    final ids = [for (final r in rows) r.entry!.id];
    final minutes = rows.fold(0, (s, r) => s + r.minutes);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(color: c.primary),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              'Vybrané: ${entriesCount(rows.length)}, ${hm(minutes)} h',
              style: semi,
            ),
          ),
          AppButton(
            'Rozdeliť',
            kind: Kind.ghost,
            icon: Icons.vertical_split_outlined,
            radius: radius,
            onPressed: rows.length == 1 && rows.single.minutes > 1
                ? () => openDialog<void>(
                    context,
                    SplitDialog(entry: rows.single.entry!),
                  )
                : null,
          ),
          AppButton(
            'Zlúčiť',
            kind: Kind.ghost,
            icon: Icons.merge_rounded,
            radius: radius,
            onPressed: rows.length > 1
                ? () => guard(context, () => app.entries.merge(ids))
                : null,
          ),
          AppButton(
            'Zmazať',
            kind: Kind.danger,
            icon: Icons.delete_outline_rounded,
            radius: radius,
            onPressed: () async {
              if (await confirmDelete(context, ids.length) && context.mounted) {
                await guard(context, () => app.entries.delete(ids));
              }
            },
          ),
          AppButton(
            'Odoslať do Redmine',
            kind: Kind.primary,
            radius: radius,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}

/// Tabuľka záznamov s nadpisom a súčtom.
class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.icon,
    required this.rows,
    this.selected = const {},
    this.allSelected = false,
    this.action,
    this.onSelect,
    this.onSelectAll,
  });
  final String title;
  final IconData icon;
  final List<DayRow> rows;
  final Set<int> selected;
  final bool allSelected;
  final VoidCallback? action;
  final void Function(int id, bool on)? onSelect;
  final ValueChanged<bool>? onSelectAll;

  static Widget _cells(List<Widget> cells) => Padding(
    padding: const EdgeInsets.only(left: 16, right: 10),
    child: Row(
      children: [
        SizedBox(width: 44, child: cells[0]),
        SizedBox(width: 118, child: cells[1]),
        Expanded(flex: 5, child: cells[2]),
        const SizedBox(width: 16),
        Expanded(child: cells[3]),
        SizedBox(width: 70, child: cells[4]),
        const SizedBox(width: 20),
        SizedBox(width: 200, child: cells[5]),
        SizedBox(width: 76, child: cells[6]),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget head(String s, [TextAlign a = TextAlign.start]) => Text(
      s,
      textAlign: a,
      style: semi.copyWith(fontSize: 13, color: c.muted),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Icon(icon, size: 18),
            Text(title, style: semi.copyWith(fontSize: 16)),
            Text(
              '${hm(AppController.total(rows))} h',
              style: numeric.copyWith(fontSize: 16, color: c.muted),
            ),
            const Spacer(),
            if (action != null)
              AppButton(
                'Odoslať deň '
                '${hm(rows.where((r) => r.selectable).fold(0, (s, r) => s + r.minutes))} h',
                icon: Icons.send_rounded,
                height: 34,
                onPressed: action,
              ),
          ],
        ),
        AppCard(
          child: Column(
            children: [
              SizedBox(
                height: 34,
                child: _cells([
                  if (onSelectAll != null)
                    _Check(
                      label: 'Vybrať všetky',
                      value: allSelected,
                      onChanged: onSelectAll!,
                    )
                  else
                    const SizedBox(),
                  head('Čas'),
                  head('Úloha a komentár'),
                  head('Aktivita'),
                  head('Trvanie', TextAlign.end),
                  head('Stav a ID v Redmine'),
                  const SizedBox(),
                ]),
              ),
              for (final r in rows) _row(context, r),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, DayRow r) {
    final app = AppScope.read(context);
    final c = context.c;
    final e = r.entry;
    final on = e != null && selected.contains(e.id);
    final (note, noteColor) = switch (r.state) {
      RowState.failed => (e?.error ?? '', c.error),
      RowState.verifying => (
        'Redmine neodpovedal včas. Kým sa neoverí, či záznam vznikol, '
            'znova sa neodošle.',
        c.warning,
      ),
      RowState.duplicate => (
        'V Redmine už je podobný záznam (${hm(r.remote!.minutes)}). '
            'Kliknite na stav a rozhodnite.',
        c.warning,
      ),
      _ when r.missing => ('V Redmine už neexistuje, neráta sa.', c.warning),
      _ => (r.comment, c.muted),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: on
            ? c.selected
            : r.locked
            ? c.soft
            : null,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: _cells([
        if (r.locked)
          Align(
            alignment: Alignment.centerLeft,
            child: Icon(
              Icons.lock_outline_rounded,
              size: 18,
              semanticLabel: 'Uzamknuté',
              color: c.ink,
            ),
          )
        else if (r.selectable && onSelect != null)
          _Check(
            label: 'Vybrať záznam #${r.issue.id}',
            value: on,
            onChanged: (v) => onSelect!(e!.id, v),
          )
        else
          const SizedBox(),
        if (e != null)
          Text(
            '${clock(e.startAt)}–${e.endAt == null ? 'teraz' : _end(r)}',
            style: numeric.copyWith(fontSize: 14),
          )
        else if (r.tracked case final t?)
          Text(
            '${_clockOf(t.from)}–${_clockOf(t.to)}',
            style: numeric.copyWith(fontSize: 14),
          )
        else
          Text('bez času', style: TextStyle(fontSize: 14, color: c.muted)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IssueText(
              r.issue,
              maxLines: 1,
              style: semi.copyWith(fontSize: 14, height: 1.3),
            ),
            if (note.isNotEmpty)
              Text(
                note,
                style: TextStyle(fontSize: 13, height: 1.35, color: noteColor),
              ),
          ],
        ),
        Text(
          r.activity.isEmpty ? 'chýba' : r.activity,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            color: r.activity.isEmpty ? c.warning : c.ink,
          ),
        ),
        Text(
          hm(r.minutes),
          textAlign: TextAlign.end,
          style: bold
              .merge(numeric)
              .copyWith(
                fontSize: 14,
                decoration: r.missing ? TextDecoration.lineThrough : null,
              ),
        ),
        Row(
          spacing: 8,
          children: [
            StatusChip(
              r,
              onTap: r.state == RowState.duplicate
                  ? () => openDialog<void>(context, DuplicateDialog(row: r))
                  : null,
            ),
            if (r.locked)
              Flexible(
                child: Text(
                  '${r.redmineId}',
                  overflow: TextOverflow.ellipsis,
                  style: numeric.copyWith(fontSize: 13, color: c.muted),
                ),
              ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (r.state != RowState.running)
              AppButton.icon(
                Icons.play_arrow_rounded,
                tooltip: 'Spustiť časovač na tejto úlohe',
                onPressed: r.redmineId != null && r.issue.isNone
                    ? null
                    : () => app.startIssue(r.issue, like: r),
              ),
            ?_action(context, r),
          ],
        ),
      ]),
    );
  }

  Widget? _action(BuildContext context, DayRow r) {
    final app = AppScope.read(context);
    final e = r.entry;
    return switch (r.state) {
      RowState.sent || RowState.external => null,
      RowState.verifying => AppButton.icon(
        Icons.sync_rounded,
        tooltip: 'Overiť v Redmine',
        onPressed: e!.status == EntryStatus.sending || !app.connected
            ? null
            : () => unawaited(app.verifyPending()),
      ),
      _ => AppButton.icon(
        Icons.edit_outlined,
        tooltip: 'Upraviť záznam',
        onPressed: () =>
            openDialog<void>(context, EntryDialog(entry: e, day: r.day)),
      ),
    };
  }

  String _clockOf(int minute) => hm(minute > 1440 ? minute - 1440 : minute);

  String _end(DayRow r) => dayOf(r.entry!.endAt!) == dayOf(r.entry!.startAt)
      ? clock(r.entry!.endAt!)
      : '24:00';
}

class _Check extends StatelessWidget {
  const _Check({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: SizedBox(
      width: 24,
      height: 24,
      child: Checkbox(
        semanticLabel: label,
        value: value,
        onChanged: (v) => onChanged(v ?? false),
      ),
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.row, {super.key, this.onTap});
  final DayRow row;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const lock = Icons.lock_outline_rounded;
    final (text, icon, bg, fg, border) = switch (row.state) {
      RowState.draft => ('Na odoslanie', null, null, c.warning, c.warning),
      RowState.running => ('Beží', null, c.running, c.runningInk, c.running),
      RowState.failed => (
        'Neodoslané',
        Icons.warning_amber_rounded,
        c.errorBg,
        c.error,
        c.errorBg,
      ),
      RowState.verifying => (
        'Overuje sa',
        Icons.schedule_rounded,
        null,
        c.warning,
        c.warning,
      ),
      RowState.duplicate => (
        'Možná duplicita',
        Icons.warning_amber_rounded,
        null,
        c.warning,
        c.warning,
      ),
      RowState.sent => ('Odoslané', lock, c.primary, c.primaryInk, c.primary),
      RowState.external => ('Z Redmine', lock, null, c.primary, c.primary),
    };
    return Material(
      color: bg ?? Colors.transparent,
      shape: StadiumBorder(side: BorderSide(color: border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 26,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                if (icon != null) Icon(icon, size: 14, color: fg),
                Text(text, style: semi.copyWith(fontSize: 13, color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
