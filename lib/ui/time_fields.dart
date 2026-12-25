import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../domain/format.dart';
import 'masks.dart';
import 'theme.dart';
import 'widgets.dart';

/// Spoločné správanie polí s maskou: pri vstupe do poľa sa označí celý obsah,
/// pri odchode sa nedopísaná hodnota doplní, chybná sa označí.
class _MaskField extends StatefulWidget {
  const _MaskField({
    required this.controller,
    required this.label,
    required this.formatters,
    required this.complete,
    required this.error,
    this.radius = 8,
    this.hint,
    this.icon,
    this.tooltip,
    this.onPick,
    this.onChanged,
    this.autofocus = false,
  });
  final TextEditingController controller;
  final String label;
  final List<TextInputFormatter> formatters;

  /// Úplný tvar nedopísanej hodnoty, null = nedá sa doplniť.
  final String? Function(String text) complete;
  final String? Function(String text) error;
  final double radius;
  final String? hint, tooltip;
  final IconData? icon;
  final Future<String?> Function(BuildContext field)? onPick;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  @override
  State<_MaskField> createState() => _MaskFieldState();
}

class _MaskFieldState extends State<_MaskField> {
  final _focus = FocusNode();
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _focusChanged() {
    _entered = _focus.hasFocus;
    if (_focus.hasFocus) {
      _selectAll();
    } else {
      final t = widget.controller.text;
      final full = t.isEmpty ? null : widget.complete(t);
      if (full != null && full != t) _set(full);
    }
    setState(() {});
  }

  void _selectAll() => widget.controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: widget.controller.text.length,
  );

  void _set(String text) {
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final text = widget.controller.text;
        // Rozpísaná hodnota ešte nie je chyba.
        final typing = _focus.hasFocus && widget.complete(text) != text;
        return AppField(
          controller: widget.controller,
          label: widget.label,
          error: text.isEmpty || typing ? null : widget.error(text),
          hint: widget.hint,
          radius: widget.radius,
          autofocus: widget.autofocus,
          focusNode: _focus,
          formatters: widget.formatters,
          onChanged: widget.onChanged,
          onTap: () {
            if (_entered) _selectAll();
            _entered = false;
          },
          suffix: widget.onPick == null
              ? null
              : Builder(
                  builder: (context) => ExcludeFocus(
                    child: IconButton(
                      tooltip: widget.tooltip,
                      icon: Icon(widget.icon, size: 18),
                      color: c.muted,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () async {
                        final field = this.context;
                        final picked = await widget.onPick!(field);
                        if (picked != null && mounted) _set(picked);
                      },
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.controller,
    this.label = 'Dátum',
    this.radius = 8,
    this.onChanged,
    this.autofocus = false,
  });
  final TextEditingController controller;
  final String label;
  final double radius;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  /// Deň a mesiac bez roka patria do tohto roka.
  static String? _complete(String text) {
    final d =
        parseSkDate(text) ??
        parseSkDate(
          '${text.trim().replaceFirst(RegExp(r'\.?$'), '.')} '
          '${DateTime.now().year}',
        );
    return d == null ? null : fieldDate(d);
  }

  @override
  Widget build(BuildContext context) => _MaskField(
    controller: controller,
    label: label,
    radius: radius,
    hint: 'dd. mm. rrrr',
    autofocus: autofocus,
    formatters: [DigitMask.date()],
    complete: _complete,
    error: (t) => parseSkDate(t) == null ? 'Taký dátum nie je' : null,
    icon: Icons.calendar_today_rounded,
    tooltip: 'Vybrať z kalendára',
    onChanged: onChanged,
    onPick: (field) async {
      final d = await _pickDate(field, parseSkDate(controller.text));
      return d == null ? null : fieldDate(d);
    },
  );
}

class ClockField extends StatelessWidget {
  const ClockField({
    super.key,
    required this.controller,
    required this.label,
    this.radius = 8,
    this.after,
    this.overnight = false,
    this.onChanged,
  });
  final TextEditingController controller;
  final String label;
  final double radius;

  /// Začiatok, od ktorého sa ponúka koniec. null = pole je začiatok.
  final int? Function()? after;

  /// Koniec môže byť aj nasledujúci deň.
  final bool overnight;
  final ValueChanged<String>? onChanged;

  String? _error(String t) {
    final m = parseClock(t);
    return m == null || (m == 1440 && after == null) ? 'Neplatný čas' : null;
  }

  @override
  Widget build(BuildContext context) => _MaskField(
    controller: controller,
    label: label,
    radius: radius,
    hint: 'hh:mm',
    formatters: [DigitMask.clock()],
    complete: (t) {
      final m = parseClock(t);
      return m == null ? null : fieldClock(m);
    },
    error: _error,
    icon: Icons.schedule_rounded,
    tooltip: 'Vybrať čas',
    onChanged: onChanged,
    onPick: (field) async {
      final from = after?.call();
      final now = parseClock(controller.text);
      final options = <(int, String)>[
        if (from == null)
          for (var m = 0; m < 1440; m += 15) (m, fieldClock(m))
        else
          for (
            var m = (from ~/ 15 + 1) * 15;
            m <= 1440 || (overnight && m < from + 1440);
            m += 15
          )
            (
              m,
              '${fieldClock(m > 1440 ? m - 1440 : m)}'
                  '${m > 1440 ? ' ďalší deň' : ''}  (${hm(m - from)})',
            ),
      ];
      if (options.isEmpty) return null;
      final wanted = now == null
          ? null
          : from != null && now < from
          ? now + 1440
          : now;
      final near = wanted == null
          ? options.first.$1
          : options
                .lastWhere((o) => o.$1 <= wanted, orElse: () => options.first)
                .$1;
      final r = await pick<int>(
        field,
        options,
        selected: near,
        width: 200,
        search: false,
      );
      return r == null ? null : fieldClock(r.$1 > 1440 ? r.$1 - 1440 : r.$1);
    },
  );
}

class LengthField extends StatelessWidget {
  const LengthField({
    super.key,
    required this.controller,
    this.radius = 8,
    this.onChanged,
  });
  final TextEditingController controller;
  final double radius;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => _MaskField(
    controller: controller,
    label: 'Trvanie',
    radius: radius,
    hint: 'h:mm',
    formatters: [LengthMask()],
    complete: (t) {
      final m = parseDuration(t);
      return m == null ? null : hm(m);
    },
    error: (t) {
      final m = parseDuration(t);
      return m == null
          ? 'Neplatné'
          : m == 0
          ? 'Viac ako 0:00'
          : m >= 1440
          ? 'Menej ako 24 h'
          : null;
    },
    onChanged: onChanged,
  );
}

Future<DateTime?> _pickDate(BuildContext field, DateTime? selected) {
  final box = field.findRenderObject()! as RenderBox;
  final anchor = box.localToGlobal(Offset.zero) & box.size;
  final now = DateTime.now();
  final first = DateTime(2000), last = DateTime(now.year + 5, 12, 31);
  var initial = selected == null
      ? DateTime(now.year, now.month, now.day)
      : startOfDay(selected);
  if (initial.isBefore(first) || initial.isAfter(last)) initial = now;
  const width = 320.0, height = 340.0;
  return showDialog<DateTime>(
    context: field,
    barrierColor: Colors.transparent,
    animationStyle: AnimationStyle.noAnimation,
    builder: (context) {
      final c = context.c;
      final screen = MediaQuery.sizeOf(context);
      final below = anchor.bottom + 4 + height <= screen.height - 8;
      return Stack(
        children: [
          Positioned(
            left: anchor.left.clamp(8.0, screen.width - width - 8),
            top: (below ? anchor.bottom + 4 : anchor.top - height - 4).clamp(
              8.0,
              screen.height - height - 8,
            ),
            width: width,
            height: height,
            child: Material(
              color: c.card,
              elevation: 8,
              shadowColor: Colors.black38,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: c.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: CalendarDatePicker(
                initialDate: initial,
                firstDate: first,
                lastDate: last,
                onDateChanged: (d) => Navigator.pop(context, dayOf(d)),
              ),
            ),
          ),
        ],
      );
    },
  );
}
