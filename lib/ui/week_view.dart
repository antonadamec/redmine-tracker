import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../domain/models.dart';
import '../services/app_controller.dart';
import 'overview_screen.dart';
import 'tape.dart';
import 'theme.dart';
import 'widgets.dart';

class WeekView extends StatelessWidget {
  const WeekView({super.key, required this.monday, required this.onDay});
  final DateTime monday;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final days = [for (var i = 0; i < 7; i++) addDays(monday, i)];
    final rows = {for (final d in days) d: app.rowsFor(d)};
    final all = [for (final r in rows.values) ...r];
    final tapes = {for (final d in days) d: tapeOf(rows[d]!, app.now())};
    final hours = tapeHours([for (final t in tapes.values) ...t]);

    final byIssue = <IssueRef, Map<DateTime, int>>{};
    for (final r in all.where(AppController.counted)) {
      final m = byIssue[r.issue] ??= {};
      m[r.day] = (m[r.day] ?? 0) + r.minutes;
    }
    int total(Map<DateTime, int> m) => m.values.fold(0, (a, b) => a + b);
    final issues = byIssue.entries.toList()
      ..sort((a, b) => total(b.value).compareTo(total(a.value)));

    final small = semi.copyWith(fontSize: 13, color: c.muted);
    Widget right(String s, double width, [TextStyle? style]) => SizedBox(
      width: width,
      child: Text(
        s,
        textAlign: TextAlign.end,
        style: numeric.copyWith(fontSize: 14).merge(style),
      ),
    );

    Widget dayLine(DateTime d) {
      final list = rows[d]!;
      final sum = AppController.total(list);
      final balance = app.dayBalance(d);
      final past = d.isBefore(app.today);
      final name =
          '${weekdays[d.weekday - 1]} ${d.day}. ${d.month}.'
          '${balance.holiday == null ? '' : ', ${balance.holiday}'}';
      return InkWell(
        onTap: () => onDay(d),
        borderRadius: BorderRadius.circular(8),
        child: Row(
          spacing: 14,
          children: [
            SizedBox(
              width: 150,
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.2,
                  fontWeight: d == app.today
                      ? FontWeight.w700
                      : list.isEmpty
                      ? FontWeight.w400
                      : FontWeight.w600,
                  color: list.isEmpty && d != app.today ? c.muted : c.ink,
                ),
              ),
            ),
            Expanded(
              child: DayTape(
                segments: tapes[d]!,
                hours: hours,
                external: AppController.total(list, RowState.external),
                height: list.isEmpty ? 16 : 34,
                showHours: false,
              ),
            ),
            right(hm(sum), 56, sum == 0 ? TextStyle(color: c.muted) : bold),
            right(
              past && (balance.fund > 0 || balance.balance != 0)
                  ? signedHm(balance.balance)
                  : '',
              64,
              semi.copyWith(color: c.balance(balance.balance)),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Totals(all),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 6,
            children: [
              Row(
                spacing: 14,
                children: [
                  const Spacer(),
                  SizedBox(
                    width: 56,
                    child: Text(
                      'Spolu',
                      textAlign: TextAlign.end,
                      style: small,
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      'Zostatok',
                      textAlign: TextAlign.end,
                      style: small,
                    ),
                  ),
                ],
              ),
              for (final d in days) dayLine(d),
              Padding(
                padding: const EdgeInsets.only(left: 164, right: 148),
                child: HourScale(hours: hours, color: c.muted),
              ),
            ],
          ),
        ),
        if (issues.isNotEmpty)
          AppCard(
            child: Column(
              children: [
                _line(
                  context,
                  first: true,
                  label: Text('Úloha', style: small),
                  cells: [
                    for (final d in days)
                      right(weekdaysShort[d.weekday - 1], 62, small),
                    right('Spolu', 80, small),
                  ],
                ),
                for (final i in issues)
                  _line(
                    context,
                    label: Text(
                      i.key.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: semi.copyWith(fontSize: 14),
                    ),
                    cells: [
                      for (final d in days)
                        i.value[d] == null
                            ? right('–', 62, TextStyle(color: c.muted))
                            : right(hm(i.value[d]!), 62),
                      right(hm(total(i.value)), 80, bold),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _line(
    BuildContext context, {
    required Widget label,
    required List<Widget> cells,
    bool first = false,
  }) => Container(
    height: first ? 34 : 42,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      border: first ? null : Border(top: BorderSide(color: context.c.line)),
    ),
    child: Row(
      children: [
        Expanded(child: label),
        ...cells,
      ],
    ),
  );
}
