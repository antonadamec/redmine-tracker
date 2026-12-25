import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import '../services/app_controller.dart';
import 'issue_link.dart';
import 'theme.dart';

enum TapeStyle { sent, external, draft, running, away }

class TapeSegment {
  const TapeSegment(
    this.from,
    this.to,
    this.style, [
    this.label = '',
    this.issueId = 0,
  ]);

  /// Minúty od polnoci.
  final int from, to;
  final TapeStyle style;
  final String label;

  /// Pri úlohe je popis odkazom na ňu.
  final int issueId;
}

/// Úseky dňa: plné = odoslané, obrys = z Redmine, šrafované = na odoslanie,
/// oranžové = beží.
List<TapeSegment> tapeOf(Iterable<DayRow> rows, DateTime now) => [
  for (final r in rows)
    if (r.entry case final e?) ...[
      if (!r.missing)
        () {
          final from = minuteOfDay(e.startAt, r.day);
          final to = minuteOfDay(e.endAt ?? now, r.day);
          return TapeSegment(
            from,
            max(from, to),
            switch (r.state) {
              RowState.running => TapeStyle.running,
              RowState.sent => TapeStyle.sent,
              _ => TapeStyle.draft,
            },
            r.issue.isNone ? 'bez úlohy' : '${r.issue.id}',
            r.issue.id,
          );
        }(),
    ] else if (r.tracked case final t?)
      TapeSegment(
        t.from,
        min(t.to, 1440),
        TapeStyle.external,
        r.issue.isNone ? 'bez úlohy' : '${r.issue.id}',
        r.issue.id,
      ),
];

/// Rozsah hodín, do ktorého sa zmestia všetky úseky (bežne 7 až 18).
(int, int) tapeHours(Iterable<TapeSegment> segments) {
  var from = 7, to = 18;
  for (final s in segments) {
    from = min(from, s.from ~/ 60);
    to = max(to, (s.to / 60).ceil());
  }
  return (from, min(24, to));
}

class DayTape extends StatelessWidget {
  const DayTape({
    super.key,
    required this.segments,
    required this.hours,
    this.external = 0,
    this.height = 36,
    this.onBand = false,
    this.showHours = true,
  });
  final List<TapeSegment> segments;
  final (int, int) hours;

  /// Minúty z Redmine bez času od–do.
  final int external;
  final double height;
  final bool onBand, showHours;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final track = onBand ? c.bandTrack : c.soft;
    final text = onBand ? Colors.white : c.ink;
    final sent = onBand ? c.bandSent : c.primary;
    final sentInk = onBand ? c.bandSentInk : c.primaryInk;
    final hatch = onBand ? c.bandHatch : c.field;
    final muted = onBand ? c.bandMuted : c.muted;
    final radius = BorderRadius.circular(innerRadius(10, 4));
    final (a, b) = hours;
    final span = (b - a) * 60;

    Widget segment(TapeSegment s, double width) {
      final (bg, fg) = switch (s.style) {
        TapeStyle.sent => (sent, sentInk),
        TapeStyle.running => (c.running, c.runningInk),
        _ => (Colors.transparent, text),
      };
      Widget? label;
      if (s.label.isNotEmpty && width > 64 && height > 24) {
        final style = semi.copyWith(fontSize: 13, color: fg, height: 1.2);
        label = s.issueId > 0
            ? IssueLink(s.issueId, text: s.label, style: style, color: fg)
            : Text(
                s.label,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: style,
              );
        if (s.style == TapeStyle.draft) {
          label = Container(
            color: track,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: label,
          );
        }
        if (s.style == TapeStyle.sent || s.style == TapeStyle.external) {
          label = Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(Icons.lock_outline_rounded, size: 13, color: fg),
              label,
            ],
          );
        }
      }
      return CustomPaint(
        painter: s.style == TapeStyle.draft ? HatchPainter(hatch) : null,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: switch (s.style) {
              TapeStyle.draft => Border.all(color: hatch),
              TapeStyle.external => Border.all(color: sent),
              TapeStyle.away => Border.all(color: muted),
              _ => null,
            },
          ),
          child: label,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: height,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: track,
            borderRadius: BorderRadius.circular(10),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              return Stack(
                children: [
                  for (final s in segments)
                    () {
                      final left = (s.from - a * 60) / span * w;
                      final width = max(3.0, (s.to - s.from) / span * w - 2);
                      return Positioned(
                        left: left + 1,
                        width: width,
                        top: 0,
                        bottom: 0,
                        child: segment(s, width),
                      );
                    }(),
                  if (external > 0)
                    Positioned(
                      right: 2,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: track,
                          borderRadius: radius,
                          border: Border.all(color: sent),
                        ),
                        child: Text(
                          height > 24
                              ? '+${hm(external)} z Redmine'
                              : '+${hm(external)}',
                          style: semi.copyWith(
                            fontSize: height > 24 ? 13 : 11,
                            height: 1,
                            color: text,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (showHours) ...[
          const SizedBox(height: 4),
          HourScale(hours: hours, color: muted),
        ],
      ],
    );
  }
}

class HourScale extends StatelessWidget {
  const HourScale({super.key, required this.hours, required this.color});
  final (int, int) hours;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final (a, b) = hours;
    final step = b - a > 14 ? 2 : 1;
    return SizedBox(
      height: 16,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (var h = a; h <= b; h += step)
              Positioned(
                left: (4 + (h - a) / (b - a) * (box.maxWidth - 8) - 20).clamp(
                  0,
                  box.maxWidth - 40,
                ),
                width: 40,
                child: Text(
                  '$h:00',
                  textAlign: h == a
                      ? TextAlign.start
                      : h == b
                      ? TextAlign.end
                      : TextAlign.center,
                  style: numeric.copyWith(
                    fontSize: 12,
                    height: 1.2,
                    color: color,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class HatchPainter extends CustomPainter {
  const HatchPainter(this.color, {this.gap = 8, this.radius = 6});
  final Color color;
  final double gap, radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
    );
    for (var x = 0.0; x < size.width + size.height; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(HatchPainter old) => old.color != color;
}

/// Malá šrafovaná značka do legendy.
class HatchMark extends StatelessWidget {
  const HatchMark(this.color, {super.key});
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: HatchPainter(color, gap: 5, radius: 4),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: const SizedBox.expand(),
    ),
  );
}
