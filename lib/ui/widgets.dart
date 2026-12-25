import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../redmine/redmine_client.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart';
import '../services/sync_store.dart';
import 'theme.dart';

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({super.key, required AppController app, required super.child})
    : super(notifier: app);

  /// Sleduje zmeny.
  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Len na zavolanie akcie.
  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// Spustí akciu a prípadnú chybu ukáže zrozumiteľne.
Future<bool> guard(BuildContext context, Future<void> Function() run) async {
  final app = AppScope.read(context);
  try {
    await run();
    return true;
  } on UserError catch (e) {
    app.notice.value = e.message;
  } on RedmineException catch (e) {
    app.notice.value = e.message;
  } on SyncException catch (e) {
    app.notice.value = e.message;
  }
  return false;
}

enum Kind { primary, outline, ghost, danger, running }

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    this.icon,
    this.kind = Kind.outline,
    this.height = 40,
    this.radius = 8,
    this.onPressed,
  }) : tooltip = null;

  const AppButton.icon(
    IconData this.icon, {
    super.key,
    required String this.tooltip,
    this.kind = Kind.ghost,
    this.height = 36,
    this.radius = 8,
    this.onPressed,
  }) : label = null;

  final String? label, tooltip;
  final IconData? icon;
  final Kind kind;
  final double height, radius;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg, border) = switch (kind) {
      Kind.primary => (c.primary, c.primaryInk, c.primary),
      Kind.outline => (c.card, c.ink, c.field),
      Kind.ghost => (Colors.transparent, c.ink, Colors.transparent),
      Kind.danger => (Colors.transparent, c.error, Colors.transparent),
      Kind.running => (c.running, c.runningInk, c.running),
    };
    final button = TextButton(
      onPressed: onPressed,
      style:
          TextButton.styleFrom(
            foregroundColor: fg,
            backgroundColor: bg,
            disabledForegroundColor: fg.withValues(alpha: .5),
            disabledBackgroundColor: bg == Colors.transparent
                ? bg
                : bg.withValues(alpha: .5),
            minimumSize: Size(label == null ? height : 0, height),
            maximumSize: Size(double.infinity, height),
            padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 15),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: const TextStyle(
              fontFamily: 'Red Hat Text',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ).copyWith(
            shape: WidgetStateProperty.resolveWith(
              (s) => RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
                side: s.contains(WidgetState.focused)
                    ? BorderSide(color: c.running, width: 3)
                    : BorderSide(color: border),
              ),
            ),
          ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) Icon(icon, size: 18),
          if (icon != null && label != null) const SizedBox(width: 8),
          if (label != null) Text(label!, softWrap: false),
        ],
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.expand = false,
  });
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget item(MapEntry<T, String> o) {
      final on = o.key == value;
      return Semantics(
        selected: on,
        child: TextButton(
          onPressed: () => onChanged(o.key),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: on ? c.card : Colors.transparent,
            foregroundColor: on ? c.ink : c.muted,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(innerRadius(10, 4)),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Red Hat Text',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(o.value, softWrap: false),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final o in options.entries)
            expand ? Expanded(child: item(o)) : item(o),
        ],
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.c.card,
      borderRadius: BorderRadius.circular(cardRadius),
    ),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: context.c.line),
      borderRadius: BorderRadius.circular(cardRadius),
    ),
    clipBehavior: Clip.antiAlias,
    padding: padding,
    child: child,
  );
}

/// Pole s popisom hore a chybou dole.
class Labeled extends StatelessWidget {
  const Labeled(this.label, {super.key, required this.child, this.error});
  final String label;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: semi.copyWith(fontSize: 14)),
      const SizedBox(height: 6),
      child,
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            error!,
            style: TextStyle(fontSize: 13, color: context.c.error),
          ),
        ),
    ],
  );
}

InputDecoration fieldDecoration(
  BuildContext context, {
  double radius = 8,
  bool error = false,
  String? hint,
  Widget? suffix,
}) {
  final c = context.c;
  OutlineInputBorder border(Color color, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color, width: w),
  );
  final normal = border(error ? c.error : c.field, error ? 2 : 1);
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: c.card,
    hoverColor: Colors.transparent,
    hintText: hint,
    hintStyle: TextStyle(color: c.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    enabledBorder: normal,
    disabledBorder: border(c.line, 1),
    focusedBorder: border(c.primary, 2),
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(minHeight: 36),
  );
}

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.controller,
    this.label,
    this.error,
    this.hint,
    this.radius = 8,
    this.maxLines = 1,
    this.obscure = false,
    this.align = TextAlign.start,
    this.suffix,
    this.formatters,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.focusNode,
    this.onTap,
  });
  final TextEditingController controller;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final String? label, error, hint;
  final double radius;
  final int maxLines;
  final bool obscure, autofocus;
  final TextAlign align;
  final Widget? suffix;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String>? onChanged, onSubmitted;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      onTap: onTap,
      obscureText: obscure,
      autofocus: autofocus,
      maxLines: maxLines,
      textAlign: align,
      inputFormatters: formatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 15, height: 1.2),
      decoration: fieldDecoration(
        context,
        radius: radius,
        error: error != null,
        hint: hint,
        suffix: suffix,
      ),
    );
    return label == null ? field : Labeled(label!, error: error, child: field);
  }
}

/// Pole, ktoré vyzerá ako vstup, ale po kliknutí otvorí výber.
class PickerBox extends StatelessWidget {
  const PickerBox(
    this.text, {
    super.key,
    this.onTap,
    this.radius = 8,
    this.error = false,
    this.muted = false,
    this.height = 42,
  });
  final String text;
  final VoidCallback? onTap;
  final double radius, height;
  final bool error, muted;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(
          color: error ? c.error : c.field,
          width: error ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      color: muted ? c.muted : c.ink,
                    ),
                  ),
                ),
                Icon(Icons.expand_more_rounded, size: 20, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zoznam volieb pod daným miestom. Dlhý zoznam sa dá prehľadávať.
Future<(T,)?> pick<T>(
  BuildContext context,
  List<(T, String)> options, {
  T? selected,
  double width = 280,
  bool search = true,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(Offset.zero);
  return showDialog<(T,)>(
    context: context,
    barrierColor: Colors.transparent,
    animationStyle: AnimationStyle.noAnimation,
    builder: (_) => _PickList<T>(
      options: options,
      selected: {selected},
      search: search,
      anchor: origin & box.size,
      width: box.size.width > width ? box.size.width : width,
    ),
  );
}

/// Zoznam, ktorý po kliknutí ostane otvorený, zatvorí sa kliknutím mimo.
/// [onTap] vráti nový výber, [multiple] určí voľby so zaškrtávacím políčkom.
Future<void> pickMany<T>(
  BuildContext context,
  List<(T, String)> options, {
  required Set<T> selected,
  required bool Function(T) multiple,
  required Set<T> Function(T) onTap,
  double width = 280,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(Offset.zero);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    animationStyle: AnimationStyle.noAnimation,
    builder: (_) => _PickList<T>(
      options: options,
      selected: selected,
      multiple: multiple,
      onTap: onTap,
      anchor: origin & box.size,
      width: box.size.width > width ? box.size.width : width,
    ),
  );
}

class _PickList<T> extends StatefulWidget {
  const _PickList({
    required this.options,
    required this.selected,
    required this.anchor,
    required this.width,
    this.multiple,
    this.onTap,
    this.search = true,
  });
  final bool search;
  final List<(T, String)> options;
  final Set<T?> selected;
  final bool Function(T)? multiple;
  final Set<T> Function(T)? onTap;
  final Rect anchor;
  final double width;
  @override
  State<_PickList<T>> createState() => _PickListState<T>();
}

class _PickListState<T> extends State<_PickList<T>> {
  String _filter = '';
  late final _scroll = ScrollController(
    initialScrollOffset: _firstSelected < 5 ? 0 : (_firstSelected - 4) * 38.0,
  );
  int get _firstSelected =>
      widget.options.indexWhere((o) => widget.selected.contains(o.$1));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  late Set<T?> _selected = widget.selected;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final screen = MediaQuery.sizeOf(context);
    final long = widget.search && widget.options.length > 12;
    final shown = [
      for (final o in widget.options)
        if (o.$2.toLowerCase().contains(_filter.toLowerCase())) o,
    ];
    final wanted = widget.options.length * 38.0 + 12 + (long ? 56 : 0);
    final height = wanted.clamp(50.0, 360.0);
    final below = widget.anchor.bottom + 4 + height <= screen.height - 8;
    return Stack(
      children: [
        Positioned(
          left: widget.anchor.left.clamp(
            8.0,
            (screen.width - widget.width - 8).clamp(8.0, double.infinity),
          ),
          top: below
              ? widget.anchor.bottom + 4
              : (widget.anchor.top - height - 4).clamp(8.0, screen.height),
          width: widget.width,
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
            child: Column(
              children: [
                if (long)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                    child: TextField(
                      autofocus: true,
                      onChanged: (v) => setState(() => _filter = v),
                      style: const TextStyle(fontSize: 15, height: 1.2),
                      decoration: fieldDecoration(
                        context,
                        radius: innerRadius(12, 6, 1),
                        hint: 'Hľadať',
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(6),
                    children: [
                      for (final (value, label) in shown)
                        InkWell(
                          autofocus: !long && _selected.contains(value),
                          borderRadius: BorderRadius.circular(
                            innerRadius(12, 6, 1),
                          ),
                          onTap: () {
                            final tap = widget.onTap;
                            if (tap == null) {
                              Navigator.pop(context, (value,));
                            } else {
                              setState(() => _selected = tap(value));
                            }
                          },
                          child: Container(
                            height: 38,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _selected.contains(value)
                                  ? c.selected
                                  : null,
                              borderRadius: BorderRadius.circular(
                                innerRadius(12, 6, 1),
                              ),
                            ),
                            child: Row(
                              spacing: 8,
                              children: [
                                if (widget.multiple?.call(value) ?? false)
                                  Icon(
                                    _selected.contains(value)
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 18,
                                    color: _selected.contains(value)
                                        ? c.primary
                                        : c.field,
                                  ),
                                Expanded(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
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

class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.error,
    this.placeholder = 'Vyberte',
    this.radius = 8,
    this.height = 42,
  });
  final List<(T, String)> options;
  final T? value;
  final ValueChanged<T> onChanged;
  final String? label, error;
  final String placeholder;
  final double radius, height;

  @override
  Widget build(BuildContext context) {
    final current = options.where((o) => o.$1 == value).firstOrNull;
    final box = Builder(
      builder: (context) => PickerBox(
        current?.$2 ?? placeholder,
        muted: current == null,
        error: error != null,
        radius: radius,
        height: height,
        onTap: () async {
          final r = await pick<T>(context, options, selected: value);
          if (r != null) onChanged(r.$1);
        },
      ),
    );
    return label == null ? box : Labeled(label!, error: error, child: box);
  }
}

/// Dialóg: vonkajší radius 28, padding 20, okraj 1, vnútri teda 7.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.width = 600,
  });
  final String title;
  final List<Widget> children, actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dialogRadius),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: width,
        child: Padding(
          padding: const EdgeInsets.all(dialogPadding + 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 0, 16),
                child: Text(title, style: display(24)),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: children,
                  ),
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(spacing: 8, children: actions),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> openDialog<T>(BuildContext context, Widget dialog) => showDialog<T>(
  context: context,
  barrierColor: const Color(0x75101C1B),
  builder: (_) => dialog,
);

/// Tlačidlo v dialógu, zaoblenie podľa pravidla.
AppButton dialogButton(
  String label, {
  Kind kind = Kind.outline,
  IconData? icon,
  VoidCallback? onPressed,
}) => AppButton(
  label,
  kind: kind,
  icon: icon,
  height: 44,
  radius: dialogInner,
  onPressed: onPressed,
);

/// Výrazná voľba v dialógu s vysvetlením, čo sa stane.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.title,
    required this.text,
    required this.onTap,
    this.primary = false,
  });
  final String title, text;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = primary ? c.primaryInk : c.ink;
    return Material(
      color: primary ? c.primary : c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dialogInner),
        side: BorderSide(color: primary ? c.primary : c.field),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        autofocus: primary,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: bold.copyWith(fontSize: 16, color: fg)),
                    Text(
                      text,
                      style: TextStyle(
                        fontSize: 14,
                        color: primary ? fg : c.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Upozornenie s farebným pozadím.
class WarningBox extends StatelessWidget {
  const WarningBox(this.text, {super.key, this.title, this.action});
  final String text;
  final String? title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.errorBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          spacing: 12,
          children: [
            Icon(Icons.warning_amber_rounded, color: c.error, size: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(title!, style: bold.copyWith(color: c.error)),
                  Text(
                    text,
                    style: TextStyle(
                      color: c.error,
                      fontSize: 14,
                      fontWeight: title == null
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Oneskorí volanie, kým používateľ píše.
class Debouncer {
  Timer? _timer;
  void run(VoidCallback f) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), f);
  }

  void cancel() => _timer?.cancel();
}
