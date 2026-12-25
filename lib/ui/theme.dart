import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Vnorené zaoblenie: vonkajší radius − padding − hrúbka okraja, najmenej 4.
double innerRadius(double outer, double padding, [double border = 0]) =>
    max(4, outer - padding - border);

const cardRadius = 16.0;
const dialogRadius = 28.0;
const dialogPadding = 20.0;
final dialogInner = innerRadius(dialogRadius, dialogPadding, 1);

/// Farby appky na jednom mieste. Svetlý a tmavý režim majú rovnaké role.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.card,
    required this.soft,
    required this.line,
    required this.field,
    required this.ink,
    required this.muted,
    required this.band,
    required this.bandMuted,
    required this.bandTrack,
    required this.bandSent,
    required this.bandSentInk,
    required this.bandHatch,
    required this.primary,
    required this.primaryInk,
    required this.selected,
    required this.running,
    required this.runningInk,
    required this.warning,
    required this.error,
    required this.errorBg,
  });

  static const light = AppColors(
    bg: Color(0xFFF3F3F1),
    card: Color(0xFFFFFFFF),
    soft: Color(0xFFECECE9),
    line: Color(0xFFD9DAD6),
    field: Color(0xFF858D8A),
    ink: Color(0xFF17211F),
    muted: Color(0xFF56605D),
    band: Color(0xFF0C4A57),
    bandMuted: Color(0xFFBFD8DD),
    bandTrack: Color(0xFF083A45),
    bandSent: Color(0xFF8CC5D1),
    bandSentInk: Color(0xFF062A33),
    bandHatch: Color(0xFF5E98A5),
    primary: Color(0xFF0C5F70),
    primaryInk: Color(0xFFFFFFFF),
    selected: Color(0xFFE3EFF1),
    running: Color(0xFFF47B20),
    runningInk: Color(0xFF241000),
    warning: Color(0xFFA84300),
    error: Color(0xFFB3261E),
    errorBg: Color(0xFFFCECEA),
  );

  static const dark = AppColors(
    bg: Color(0xFF141817),
    card: Color(0xFF1D2322),
    soft: Color(0xFF293130),
    line: Color(0xFF343D3B),
    field: Color(0xFF76827F),
    ink: Color(0xFFECEFEE),
    muted: Color(0xFFA5AFAC),
    band: Color(0xFF0A333C),
    bandMuted: Color(0xFFA9C6CC),
    bandTrack: Color(0xFF062229),
    bandSent: Color(0xFF6FB3C1),
    bandSentInk: Color(0xFF04222A),
    bandHatch: Color(0xFF4B8491),
    primary: Color(0xFF6CC4D5),
    primaryInk: Color(0xFF04252D),
    selected: Color(0xFF1B3339),
    running: Color(0xFFFF8F3D),
    runningInk: Color(0xFF241000),
    warning: Color(0xFFFFA663),
    error: Color(0xFFFF9D93),
    errorBg: Color(0xFF3B211E),
  );

  final Color bg, card, soft, line, field, ink, muted;
  final Color band, bandMuted, bandTrack, bandSent, bandSentInk, bandHatch;
  final Color primary, primaryInk, selected, running, runningInk;
  final Color warning, error, errorBg;

  Color balance(int minutes) => minutes > 0
      ? primary
      : minutes < 0
      ? warning
      : muted;

  @override
  AppColors copyWith() => this;
  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : other ?? this;
}

extension ThemeX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
}

const _tabular = [FontFeature.tabularFigures()];

/// Nadpisové číslo alebo titul písmom Red Hat Display.
TextStyle display(double size, {Color? color}) => TextStyle(
  fontFamily: 'Red Hat Display',
  fontWeight: FontWeight.w700,
  fontSize: size,
  height: 1.2,
  color: color,
  fontFeatures: _tabular,
);

const numeric = TextStyle(fontFeatures: _tabular);
const semi = TextStyle(fontWeight: FontWeight.w600);
const bold = TextStyle(fontWeight: FontWeight.w700);

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? AppColors.light : AppColors.dark;
  final base = ThemeData(
    brightness: brightness,
    fontFamily: 'Red Hat Text',
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.primaryInk,
      surface: c.card,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      outline: c.field,
      outlineVariant: c.line,
      error: c.error,
      onError: c.card,
    ),
    scaffoldBackgroundColor: c.bg,
    splashFactory: NoSplash.splashFactory,
    extensions: [c],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      decoration: BoxDecoration(
        color: c.ink,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: TextStyle(color: c.card, fontSize: 13),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.line),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      side: BorderSide(color: c.field, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 520,
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(
        color: c.card,
        fontFamily: 'Red Hat Text',
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
