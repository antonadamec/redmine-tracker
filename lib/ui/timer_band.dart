import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../domain/models.dart';
import '../services/app_controller.dart';
import 'issue_link.dart';
import 'tape.dart';
import 'theme.dart';
import 'widgets.dart';

/// Horný pás s časovačom, zostatkami a páskou dneška. Je na každej obrazovke.
class TimerBand extends StatelessWidget {
  const TimerBand({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Container(
      color: c.band,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: ValueListenableBuilder(
        valueListenable: app.ticker,
        builder: (context, _, _) {
          final running = app.timer.running;
          final now = app.now();
          final last = app.recent(1).firstOrNull;
          final issue = running == null ? last : app.issueRef(running.issueId);
          final rows = app.rowsFor(app.today);
          final segments = tapeOf(rows, now);
          final today = app.dayBalance(app.today);
          final month = app.monthBalance(monthOf(app.today));
          final subtitle = running == null
              ? issue == null
                    ? 'Alebo ho spustite naprázdno a úlohu doplňte neskôr.'
                    : 'Časovač nebeží. Naposledy použitá úloha.'
              : [
                  if (issue!.project.isNotEmpty) issue.project,
                  if (running.activityName.isNotEmpty) running.activityName,
                  'od ${clock(running.startAt)}. ${switch (running.device) {
                    final name? => 'Beží na zariadení $name.',
                    _ when app.devices != null => 'Synchronizuje sa.',
                    _ => 'Uložené len v tomto ${app.here}.',
                  }}',
                ].join(', ');

          return Column(
            spacing: 12,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 222,
                    child: Text(
                      running == null
                          ? '0:00:00'
                          : hms(now.difference(running.startAt)),
                      maxLines: 1,
                      softWrap: false,
                      style: display(
                        52,
                        color: running == null ? c.bandMuted : Colors.white,
                      ).copyWith(height: 1, letterSpacing: -1),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        IssueText(
                          issue ?? IssueRef.none,
                          after: issue == null
                              ? 'Vyberte úlohu a spustite časovač'
                              : null,
                          linkColor: c.bandSent,
                          maxLines: 1,
                          style: semi.copyWith(
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: c.bandMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  _Stat('Dnes zostáva', hm(today.remaining)),
                  const SizedBox(width: 24),
                  _Stat('Mesačný zostatok', signedHm(month.balance)),
                  const SizedBox(width: 24),
                  if (running != null)
                    AppButton(
                      'Zastaviť',
                      icon: Icons.stop_rounded,
                      kind: Kind.running,
                      height: 48,
                      radius: 12,
                      onPressed: app.stop,
                    )
                  else
                    AppButton(
                      issue == null ? 'Spustiť bez úlohy' : 'Spustiť',
                      icon: Icons.play_arrow_rounded,
                      kind: Kind.running,
                      height: 48,
                      radius: 12,
                      onPressed: () => app.startIssue(issue ?? IssueRef.none),
                    ),
                ],
              ),
              DayTape(
                segments: segments,
                hours: tapeHours(segments),
                external: AppController.untimed(rows),
                onBand: true,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: 13, color: context.c.bandMuted)),
      Text(value, style: display(24, color: Colors.white)),
    ],
  );
}
