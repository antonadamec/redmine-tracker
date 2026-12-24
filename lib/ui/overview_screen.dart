import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../services/app_controller.dart';
import 'absence_dialog.dart';
import 'day_view.dart';
import 'entry_dialogs.dart';
import 'month_view.dart';
import 'tape.dart';
import 'theme.dart';
import 'week_view.dart';
import 'widgets.dart';

enum Span { day, week, month }

/// Obrazovka Dnes / Týždeň / Mesiac.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});
  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  Span span = Span.day;
  DateTime? _day;

  /// null = sleduje dnešok, aj keď medzitým prejde polnoc.
  DateTime get day => _day ?? AppScope.read(context).today;

  void _show(DateTime? d, [Span? s]) {
    final app = AppScope.read(context);
    setState(() {
      _day = d == app.today ? null : d;
      if (s != null) span = s;
    });
    app.ensureMonth(day);
    if (span == Span.week) app.ensureMonth(mondayOf(day));
  }

  void _move(int n) => _show(switch (span) {
    Span.day => addDays(day, n),
    Span.week => addDays(day, 7 * n),
    Span.month => addMonths(monthOf(day), n),
  });

  String get _title {
    switch (span) {
      case Span.day:
        final year = day.year == AppScope.read(context).today.year
            ? ''
            : ' ${day.year}';
        return '${longDay(day)}$year';
      case Span.week:
        final a = mondayOf(day), b = addDays(a, 6);
        final month = a.month == b.month
            ? ''
            : ' ${monthsGenitive[a.month - 1]}';
        return '${a.day}.$month až ${b.day}. ${monthsGenitive[b.month - 1]}';
      case Span.month:
        return '${months[day.month - 1]} ${day.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Row(
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      _title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: display(26),
                    ),
                  ),
                  AppButton.icon(
                    Icons.chevron_left_rounded,
                    tooltip: 'Predošlý',
                    onPressed: () => _move(-1),
                  ),
                  AppButton.icon(
                    Icons.chevron_right_rounded,
                    tooltip: 'Nasledujúci',
                    onPressed: () => _move(1),
                  ),
                  if (_day != null)
                    AppButton(
                      'Dnes',
                      kind: Kind.ghost,
                      onPressed: () => _show(null),
                    ),
                ],
              ),
            ),
            if (span != Span.week)
              AppButton(
                'Neprítomnosť',
                icon: Icons.add_rounded,
                onPressed: () =>
                    openDialog<void>(context, AbsenceDialog(day: day)),
              ),
            if (span == Span.day)
              AppButton(
                'Pridať záznam',
                icon: Icons.add_rounded,
                onPressed: () =>
                    openDialog<void>(context, EntryDialog(day: day)),
              ),
            Segmented<Span>(
              options: const {
                Span.day: 'Deň',
                Span.week: 'Týždeň',
                Span.month: 'Mesiac',
              },
              value: span,
              onChanged: (s) => _show(_day, s),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder(
          valueListenable: app.ticker,
          builder: (_, _, _) => switch (span) {
            Span.day => DayView(key: ValueKey(day), day: day),
            Span.week => WeekView(
              monday: mondayOf(day),
              onDay: (d) => _show(d, Span.day),
            ),
            Span.month => MonthView(
              month: monthOf(day),
              onDay: (d) => _show(d, Span.day),
            ),
          },
        ),
      ],
    );
  }
}

/// Súčet s farebnou značkou podľa stavu.
class Totals extends StatelessWidget {
  const Totals(this.rows, {super.key});
  final List<DayRow> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    int sum(Set<RowState> s) => rows
        .where((r) => s.contains(r.state) && AppController.counted(r))
        .fold(0, (a, r) => a + r.minutes);
    final running = sum({RowState.running});
    final external = sum({RowState.external});
    Widget item(String label, int minutes, Widget mark) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        ExcludeSemantics(child: SizedBox(width: 14, height: 14, child: mark)),
        Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
        Text(hm(minutes), style: bold.merge(numeric).copyWith(fontSize: 16)),
      ],
    );
    final corner = BorderRadius.circular(4);
    return Wrap(
      spacing: 24,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${hm(AppController.total(rows))} h', style: display(26)),
        item(
          'Odoslané',
          sum({RowState.sent}),
          DecoratedBox(
            decoration: BoxDecoration(color: c.primary, borderRadius: corner),
          ),
        ),
        item(
          'Na odoslanie',
          sum({RowState.draft, RowState.failed, RowState.verifying}),
          HatchMark(c.field),
        ),
        if (running > 0)
          item(
            'Beží',
            running,
            DecoratedBox(
              decoration: BoxDecoration(color: c.running, borderRadius: corner),
            ),
          ),
        if (external > 0)
          item(
            'Z Redmine',
            external,
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: corner,
                border: Border.all(color: c.primary, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}
