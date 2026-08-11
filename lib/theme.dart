import 'package:flutter/material.dart';

/// The MajhaLabh palette — cream paper and ink in the light theme, warm dark
/// brown and warm off-white in the dark one.
///
/// It rides on [ThemeData.extensions] rather than sitting in `static const`
/// fields, because a constant cannot change when the theme does. Read it with
/// `AppColors.of(context)`; a widget that reaches for a constant instead is
/// stuck in one theme forever, which is exactly the bug this class exists to
/// prevent.
///
/// Roles, not literal colours. `fill` is "the strong surface a pill button or a
/// selected tile is painted with" — near-black on cream in the light theme, warm
/// cream on brown in the dark one. Inverting `ink` would have given a black pill
/// on a near-black background, so the roles flip and the identity survives.
@immutable
class AppColorsExt extends ThemeExtension<AppColorsExt> {
  // Surfaces and hairlines.
  final Color screen, card, line, line2;

  // Text sitting on those surfaces, loudest first.
  final Color ink, ink2, inkSoft;

  // The strong fill: pill buttons, selected option tiles, step bullets.
  final Color fill, onFill, onFillSoft;

  // Standalone accents used against `screen`, not against a chip gradient.
  final Color coralDeep, sageDeep, whatsapp;

  // Track behind the EN | मर language toggle.
  final Color track;

  // Text on a chip gradient, loudest first.
  final Color chipInk, chipInkSoft, chipInkFaint;

  // The three chip gradients: two endpoints and the tone that reads on top.
  final Color coralA, coralB, coralOn;
  final Color sageA, sageB, sageOn;
  final Color blueA, blueB, blueOn;

  const AppColorsExt({
    required this.screen,
    required this.card,
    required this.line,
    required this.line2,
    required this.ink,
    required this.ink2,
    required this.inkSoft,
    required this.fill,
    required this.onFill,
    required this.onFillSoft,
    required this.coralDeep,
    required this.sageDeep,
    required this.whatsapp,
    required this.track,
    required this.chipInk,
    required this.chipInkSoft,
    required this.chipInkFaint,
    required this.coralA,
    required this.coralB,
    required this.coralOn,
    required this.sageA,
    required this.sageB,
    required this.sageOn,
    required this.blueA,
    required this.blueB,
    required this.blueOn,
  });

  static const light = AppColorsExt(
    screen: Color(0xFFFAF6EE),
    card: Color(0xFFFFFDF9),
    line: Color(0x121B1712),
    line2: Color(0x1F1B1712),
    ink: Color(0xFF1B1712),
    ink2: Color(0xFF3A342B),
    inkSoft: Color(0xFF736A5B),
    fill: Color(0xFF1B1712),
    onFill: Color(0xFFF5EFE3),
    onFillSoft: Color(0xFFC9BDA9),
    coralDeep: Color(0xFF8B4A31),
    sageDeep: Color(0xFF556343),
    whatsapp: Color(0xFF128C4A),
    track: Color(0xFFE4DAC8),
    chipInk: Color(0xFF231207),
    chipInkSoft: Color(0xFF5F2E1C),
    chipInkFaint: Color(0xFF7A3C26),
    coralA: Color(0xFFF0A987),
    coralB: Color(0xFFECC89F),
    coralOn: Color(0xFF8B4A31),
    sageA: Color(0xFFCDD6BB),
    sageB: Color(0xFFB7C3A0),
    sageOn: Color(0xFF556343),
    blueA: Color(0xFFBFCEDA),
    blueB: Color(0xFFA6BAC8),
    blueOn: Color(0xFF37485A),
  );

  /// A translation of the light identity, not an inversion of it. The darks are
  /// warm browns rather than charcoal, the lightest text stops short of pure
  /// white, and the chip gradients are the same three hues taken down far
  /// enough to sit still on a dark screen instead of glowing.
  static const dark = AppColorsExt(
    screen: Color(0xFF17130F),
    card: Color(0xFF221D17),
    line: Color(0x14F0E7D6),
    line2: Color(0x2BF0E7D6),
    ink: Color(0xFFF0E7D6),
    ink2: Color(0xFFD6CAB6),
    inkSoft: Color(0xFFA2967F),
    fill: Color(0xFFEDE2CE),
    onFill: Color(0xFF1F1A14),
    onFillSoft: Color(0xFF6B6153),
    coralDeep: Color(0xFFE4A183),
    sageDeep: Color(0xFFA8BC8A),
    whatsapp: Color(0xFF25D366),
    track: Color(0xFF2E271F),
    chipInk: Color(0xFFF8EFE4),
    chipInkSoft: Color(0xFFE4D2C0),
    chipInkFaint: Color(0xFFD2BCA6),
    coralA: Color(0xFF6E4029),
    coralB: Color(0xFF7C5B3C),
    coralOn: Color(0xFFF3C4A8),
    sageA: Color(0xFF3E4A32),
    sageB: Color(0xFF4B5840),
    sageOn: Color(0xFFCBD8B4),
    blueA: Color(0xFF32404E),
    blueB: Color(0xFF3C4D5D),
    blueOn: Color(0xFFBAD0E2),
  );

  /// Soft gradient for a scheme chip / hero card, chosen by `chipColor`.
  LinearGradient chip(String key) {
    final (a, b) = switch (key) {
      'sage' => (sageA, sageB),
      'blue' => (blueA, blueB),
      _ => (coralA, coralB),
    };
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [a, b],
    );
  }

  /// The tone that reads against a chip gradient — deep on the light theme's
  /// pale chips, pale on the dark theme's deep ones. Used for the tile icon.
  Color chipOn(String key) => switch (key) {
        'sage' => sageOn,
        'blue' => blueOn,
        _ => coralOn,
      };

  @override
  AppColorsExt copyWith({
    Color? screen,
    Color? card,
    Color? line,
    Color? line2,
    Color? ink,
    Color? ink2,
    Color? inkSoft,
    Color? fill,
    Color? onFill,
    Color? onFillSoft,
    Color? coralDeep,
    Color? sageDeep,
    Color? whatsapp,
    Color? track,
    Color? chipInk,
    Color? chipInkSoft,
    Color? chipInkFaint,
    Color? coralA,
    Color? coralB,
    Color? coralOn,
    Color? sageA,
    Color? sageB,
    Color? sageOn,
    Color? blueA,
    Color? blueB,
    Color? blueOn,
  }) {
    return AppColorsExt(
      screen: screen ?? this.screen,
      card: card ?? this.card,
      line: line ?? this.line,
      line2: line2 ?? this.line2,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      inkSoft: inkSoft ?? this.inkSoft,
      fill: fill ?? this.fill,
      onFill: onFill ?? this.onFill,
      onFillSoft: onFillSoft ?? this.onFillSoft,
      coralDeep: coralDeep ?? this.coralDeep,
      sageDeep: sageDeep ?? this.sageDeep,
      whatsapp: whatsapp ?? this.whatsapp,
      track: track ?? this.track,
      chipInk: chipInk ?? this.chipInk,
      chipInkSoft: chipInkSoft ?? this.chipInkSoft,
      chipInkFaint: chipInkFaint ?? this.chipInkFaint,
      coralA: coralA ?? this.coralA,
      coralB: coralB ?? this.coralB,
      coralOn: coralOn ?? this.coralOn,
      sageA: sageA ?? this.sageA,
      sageB: sageB ?? this.sageB,
      sageOn: sageOn ?? this.sageOn,
      blueA: blueA ?? this.blueA,
      blueB: blueB ?? this.blueB,
      blueOn: blueOn ?? this.blueOn,
    );
  }

  /// Every colour in a fixed order. Backs equality — and lets a test assert
  /// that [lerp] at t=1 lands exactly on the other palette, which is how a
  /// field added to the class but forgotten in [lerp] gets caught.
  List<Color> get props => [
        screen, card, line, line2,
        ink, ink2, inkSoft,
        fill, onFill, onFillSoft,
        coralDeep, sageDeep, whatsapp, track,
        chipInk, chipInkSoft, chipInkFaint,
        coralA, coralB, coralOn,
        sageA, sageB, sageOn,
        blueA, blueB, blueOn,
      ];

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AppColorsExt) return false;
    final a = props, b = other.props;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(props);

  /// Flutter calls this while animating between themes, so every field has to
  /// be here — one left out would snap while the rest slid.
  @override
  AppColorsExt lerp(ThemeExtension<AppColorsExt>? other, double t) {
    if (other is! AppColorsExt) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColorsExt(
      screen: c(screen, other.screen),
      card: c(card, other.card),
      line: c(line, other.line),
      line2: c(line2, other.line2),
      ink: c(ink, other.ink),
      ink2: c(ink2, other.ink2),
      inkSoft: c(inkSoft, other.inkSoft),
      fill: c(fill, other.fill),
      onFill: c(onFill, other.onFill),
      onFillSoft: c(onFillSoft, other.onFillSoft),
      coralDeep: c(coralDeep, other.coralDeep),
      sageDeep: c(sageDeep, other.sageDeep),
      whatsapp: c(whatsapp, other.whatsapp),
      track: c(track, other.track),
      chipInk: c(chipInk, other.chipInk),
      chipInkSoft: c(chipInkSoft, other.chipInkSoft),
      chipInkFaint: c(chipInkFaint, other.chipInkFaint),
      coralA: c(coralA, other.coralA),
      coralB: c(coralB, other.coralB),
      coralOn: c(coralOn, other.coralOn),
      sageA: c(sageA, other.sageA),
      sageB: c(sageB, other.sageB),
      sageOn: c(sageOn, other.sageOn),
      blueA: c(blueA, other.blueA),
      blueB: c(blueB, other.blueB),
      blueOn: c(blueOn, other.blueOn),
    );
  }
}

/// How widgets get at the palette.
class AppColors {
  const AppColors._();

  /// Seeds the Material [ColorScheme] so anything we haven't styled by hand
  /// (dialogs, snackbars, text selection) lands somewhere close to the identity.
  static const seed = Color(0xFF8B4A31);

  /// The palette for the current theme. Falls back to light rather than
  /// throwing, so a widget built outside a MajhaLabh theme — a bare widget
  /// test, say — still renders.
  static AppColorsExt of(BuildContext context) =>
      Theme.of(context).extension<AppColorsExt>() ?? AppColorsExt.light;
}

/// Two roles: a display face for numbers/headings, a body face for everything.
/// Defaults to the system font now; bundle Fraunces + Mukta later (see pubspec).
///
/// **The floor is 16sp** for anything someone has to read in order to act. This
/// app is written for people who are often older, often reading slowly, often
/// on a cheap screen in daylight. Twelve-point captions are for the disclaimer
/// at the bottom, not for the amount of money someone is owed.
class AppText {
  static const display = 'Fraunces';
  static const body = 'Mukta';

  /// Screen titles.
  static TextStyle title(BuildContext c, {double size = 24, Color? color}) =>
      TextStyle(
          fontSize: size,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: color ?? AppColors.of(c).ink,
          letterSpacing: 0.1);

  /// Section and card headings.
  static TextStyle heading(BuildContext c, {double size = 19, Color? color}) =>
      TextStyle(
          fontSize: size,
          height: 1.35,
          fontWeight: FontWeight.w500,
          color: color ?? AppColors.of(c).ink,
          letterSpacing: 0.1);

  /// Everything a user reads to make a decision. Never below 16.
  static TextStyle bodyText(BuildContext c, {double size = 16, Color? color}) =>
      TextStyle(
          fontSize: size < 16 ? 16 : size,
          height: 1.5,
          color: color ?? AppColors.of(c).ink2);

  /// Supporting detail beside body text — a department name, a date.
  static TextStyle label(BuildContext c, {Color? color, double size = 14}) =>
      TextStyle(
          fontSize: size, height: 1.45, color: color ?? AppColors.of(c).inkSoft);

  /// Legal small print only. Nothing actionable belongs here.
  static TextStyle micro(BuildContext c, {Color? color}) => TextStyle(
      fontSize: 12, height: 1.5, color: color ?? AppColors.of(c).inkSoft);
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? AppColorsExt.dark : AppColorsExt.light;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: p.screen,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      primary: p.ink,
      surface: p.screen,
      brightness: brightness,
    ),
    splashFactory: InkRipple.splashFactory,
    extensions: [p],
  );
}
