import 'package:material_ui/material_ui.dart';

/// Design tokens from the Tindex canvas ("Ink & Signal").
@immutable
class TindexColors extends ThemeExtension<TindexColors> {
  const TindexColors({
    required this.bg,
    required this.card,
    required this.ink,
    required this.onInk,
    required this.text2,
    required this.muted,
    required this.faint,
    required this.imagePlaceholder,
    required this.chip,
    required this.border,
    required this.divider,
    required this.accent,
    required this.skip,
    required this.danger,
    required this.hnCard,
    required this.hnText,
    required this.hnMuted,
    required this.hnAccent,
    required this.pill,
    required this.pillActive,
    required this.pillActiveText,
    required this.pillInactive,
    required this.stampBg,
    required this.toggleOff,
    required this.lessChipBg,
    required this.lessChipText,
  });

  final Color bg;
  final Color card;
  final Color ink;
  final Color onInk;
  final Color text2;
  final Color muted;
  final Color faint;
  final Color imagePlaceholder;
  final Color chip;
  final Color border;
  final Color divider;
  final Color accent;
  final Color skip;
  final Color danger;
  final Color hnCard;
  final Color hnText;
  final Color hnMuted;
  final Color hnAccent;
  final Color pill;
  final Color pillActive;
  final Color pillActiveText;
  final Color pillInactive;
  final Color stampBg;
  final Color toggleOff;
  final Color lessChipBg;
  final Color lessChipText;

  static const light = TindexColors(
    bg: Color(0xFFF4F4F0),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF111114),
    onInk: Color(0xFFFFFFFF),
    text2: Color(0xFF3D3D42),
    muted: Color(0xFF55555B),
    faint: Color(0xFF6B6B70),
    imagePlaceholder: Color(0xFFE8E6DF),
    chip: Color(0xFFE9E7E0),
    border: Color(0xFFDCDAD2),
    divider: Color(0xFFEEECE6),
    accent: Color(0xFFE8501A),
    skip: Color(0xFF3557D4),
    danger: Color(0xFFB4361A),
    hnCard: Color(0xFF111114),
    hnText: Color(0xFFF4F4F0),
    hnMuted: Color(0xFFA8A8AE),
    hnAccent: Color(0xFFFF8A5B),
    pill: Color(0xFF111114),
    pillActive: Color(0xFF2E2E33),
    pillActiveText: Color(0xFFFFFFFF),
    pillInactive: Color(0xFFA8A8AE),
    stampBg: Color(0xE6FFFFFF),
    toggleOff: Color(0xFFC9C7BF),
    lessChipBg: Color(0xFFEEF1FB),
    lessChipText: Color(0xFF2A44AD),
  );

  static const dark = TindexColors(
    bg: Color(0xFF0E0E11),
    card: Color(0xFF1B1B20),
    ink: Color(0xFFF2F2EE),
    onInk: Color(0xFF111114),
    text2: Color(0xFFC8C8CC),
    muted: Color(0xFFA3A3A9),
    faint: Color(0xFF9A9AA0),
    imagePlaceholder: Color(0xFF2A2A30),
    chip: Color(0xFF222227),
    border: Color(0xFF34343A),
    divider: Color(0xFF26262B),
    accent: Color(0xFFE8501A),
    skip: Color(0xFF6F8BFF),
    danger: Color(0xFFFF7A5C),
    hnCard: Color(0xFFF2F2EE),
    hnText: Color(0xFF0E0E11),
    hnMuted: Color(0xFF5A5A60),
    hnAccent: Color(0xFFC2410C),
    pill: Color(0xFFF2F2EE),
    pillActive: Color(0xFFD9D9D3),
    pillActiveText: Color(0xFF111114),
    pillInactive: Color(0xFF5A5A60),
    stampBg: Color(0xE60E0E11),
    toggleOff: Color(0xFF4A4A50),
    lessChipBg: Color(0xFF1C2340),
    lessChipText: Color(0xFF9DB0F5),
  );

  @override
  TindexColors copyWith() => this;

  @override
  TindexColors lerp(TindexColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension TindexThemeX on BuildContext {
  TindexColors get tx => Theme.of(this).extension<TindexColors>()!;
}

const kHeadline = 'SpaceGrotesk';
const kBody = 'Inter';

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? TindexColors.light : TindexColors.dark;
  final base = ThemeData(
    brightness: brightness,
    useMaterial3: true,
    fontFamily: kBody,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
      surface: c.bg,
      primary: c.ink,
      onPrimary: c.onInk,
    ),
    extensions: [c],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(color: c.onInk, fontFamily: kBody, fontSize: 14),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: c.ink, thumbColor: c.ink, inactiveTrackColor: c.divider),
  );
}
