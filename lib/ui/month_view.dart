import 'package:material_ui/material_ui.dart';

import '../domain/balance.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import '../services/app_controller.dart';
import 'tape.dart';
import 'theme.dart';
import 'widgets.dart';

class MonthView extends StatelessWidget {
  const MonthView({super.key, required this.month, required this.onDay});
  final DateTime month;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final m = app.monthBalance(month);
    final byDay = {for (final d in m.days) d.day: d};
    final first = mondayOf(month);
    final weeks = (month.weekday - 1 + daysInMonth(month) + 6) ~/ 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _summary(context, app, m),
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  for (final (i, w) in weekdays.indexed)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: i == 0
                              ? null
                              : Border(left: BorderSide(color: c.line)),
                        ),
                        child: Text(
                          w,
                          overflow: TextOverflow.ellipsis,
                          style: semi.copyWith(fontSize: 13, color: c.muted),
                        ),
                      ),
                    ),
                ],
              ),
              for (var w = 0; w < weeks; w++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: _cell(
                            context,
                            app,
                            addDays(first, w * 7 + i),
                            byDay[addDays(first, w * 7 + i)],
                            i > 0,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: c.muted),
            Text(
              'Všetok čas dňa už je v Redmine a nedá sa upraviť.',
              style: TextStyle(fontSize: 14, color: c.muted),
            ),
          ],
        ),
      ],
    );
  }

  Widget _summary(BuildContext context, AppController app, MonthBalance m) {
    final c = context.c;
    final external = [for (final d in m.days) ...app.rowsFor(d.day)]
        .where(
          (r) => r.state == RowState.external && app.absenceTypeOf(r) == null,
        )
        .fold(0, (s, r) => s + r.minutes);
    final until = m.balanceDay(app.today);
    final corner = BorderRadius.circular(4);
    final marks = [
      DecoratedBox(
        decoration: BoxDecoration(color: c.primary, borderRadius: corner),
      ),
      DecoratedBox(
        decoration: BoxDecoration(color: c.field, borderRadius: corner),
      ),
      HatchMark(c.field),
      DecoratedBox(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: corner,
          border: Border.all(color: c.field),
        ),
      ),
    ];
    Widget stat(String label, int minutes, [Widget? mark, String extra = '']) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 7,
              children: [
                if (mark != null) SizedBox(width: 14, height: 14, child: mark),
                Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
              ],
            ),
            Text.rich(
              TextSpan(
                text: hm(minutes),
                style: bold.merge(numeric).copyWith(fontSize: 18),
                children: [
                  TextSpan(
                    text: extra,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: c.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
    final parts = [m.worked, m.creditedAbsence, m.plannedAbsence, m.remaining];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        spacing: 32,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                until == null
                    ? 'Zostatok'
                    : 'Zostatok k ${until.day}. ${until.month}.',
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
              Text(
                signedHm(m.balance),
                style: display(44, color: c.balance(m.balance)),
              ),
              if (app.settings.carryFrom != null)
                Text(
                  'z toho prenesené ${signedHm(m.carried)}',
                  style: numeric.copyWith(fontSize: 13, color: c.muted),
                ),
            ],
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Container(
                  height: 28,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: c.soft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 2,
                    children: [
                      for (final (i, v) in parts.indexed)
                        if (v > 0) Expanded(flex: v, child: marks[i]),
                    ],
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    stat(
                      'Odpracované',
                      m.worked,
                      marks[0],
                      external > 0 ? ' z toho ${hm(external)} z Redmine' : '',
                    ),
                    stat(
                      'Započítaná neprítomnosť',
                      m.creditedAbsence,
                      marks[1],
                    ),
                    stat('Plánovaná neprítomnosť', m.plannedAbsence, marks[2]),
                    stat('Ešte odpracovať', m.remaining, marks[3]),
                    stat('Fond mesiaca', m.fund),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    AppController app,
    DateTime day,
    DayBalance? b,
    bool leftLine,
  ) {
    final c = context.c;
    final border = Border(
      top: BorderSide(color: c.line),
      left: leftLine ? BorderSide(color: c.line) : BorderSide.none,
    );
    if (b == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: c.bg, border: border),
        child: Text(
          '${day.day}. ${day.month}.',
          style: TextStyle(fontSize: 14, color: c.muted),
        ),
      );
    }
    final rows = app.rowsFor(day);
    // Neprítomnosť zapísaná v úlohe má vlastný štítok.
    final worked = AppController.total(
      rows.where((r) => app.absenceTypeOf(r) == null),
    );
    final locked = rows.isNotEmpty && rows.every((r) => r.locked);
    final external = rows.every((r) => r.state == RowState.external);
    final local = AppController.total(rows.where((r) => !r.locked));
    final isToday = day == app.today, past = day.isBefore(app.today);
    final corner = isToday
        ? Text(
            'zostáva ${hm(b.remaining)}',
            style: numeric.copyWith(fontSize: 13, color: c.muted),
          )
        : past && (b.fund > 0 || b.balance != 0)
        ? Text(
            signedHm(b.balance),
            style: semi
                .merge(numeric)
                .copyWith(fontSize: 14, color: c.balance(b.balance)),
          )
        : const SizedBox();
    return Material(
      color: b.baseFund == 0 ? c.bg : c.card,
      child: InkWell(
        onTap: () => onDay(day),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(border: border),
          foregroundDecoration: isToday
              ? BoxDecoration(border: Border.all(color: c.running, width: 2))
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isToday ? '${day.day}. dnes' : '${day.day}.',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isToday ? FontWeight.w700 : null,
                        color: isToday ? c.ink : c.muted,
                      ),
                    ),
                  ),
                  corner,
                ],
              ),
              if (worked > 0)
                Row(
                  spacing: 5,
                  children: [
                    if (locked)
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: c.muted,
                      ),
                    Text(hm(worked), style: display(20)),
                    Expanded(
                      child: Text(
                        locked
                            ? external
                                  ? 'z Redmine'
                                  : ''
                            : local > 0
                            ? 'na odoslanie ${hm(local)}'
                            : '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: numeric.copyWith(fontSize: 13, color: c.muted),
                      ),
                    ),
                  ],
                ),
              for (final a in b.absences)
                if (a.minutes! > 0 || a.effect == AbsenceEffect.fromBalance)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: day.isAfter(app.today) ? null : c.soft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: day.isAfter(app.today) ? c.field : c.soft,
                      ),
                    ),
                    child: Text(
                      '${a.name} ${hm(a.minutes!)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: semi.merge(numeric).copyWith(fontSize: 13),
                    ),
                  ),
              if (b.holiday != null)
                Text(
                  b.holiday!,
                  style: TextStyle(fontSize: 13, height: 1.3, color: c.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
