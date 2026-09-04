import 'package:flutter/material.dart';

/// The MajhaLabh palette — sand, paper and ink.
///
/// One palette. There is no dark counterpart: this app is read in daylight, and
/// the design is a single committed object rather than a scheme with a switch.
///
/// It still rides on [ThemeData.extensions] rather than sitting in `static
/// const` fields. Read it with `AppColors.of(context)`, so a widget cannot bake
/// a colour in at compile time and quietly ignore a later change.
///
/// Roles, not literal colours. `fill` is "the strong surface a pill button or a
/// selected tile is painted with", `onFill` is whatever reads on top of it.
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

  // ---- the three states a scheme card announces ----
  //
  // Solid pill backgrounds, each with the tone that reads on it. They are
  // fields rather than `withValues` tints of the accents above because these
  // three carry meaning — qualified, unconfirmed, closing — and a meaning that
  // is only a 12% wash of another colour is a meaning people miss in daylight.
  final Color good, onGood; // ✓ you qualify
  final Color warn, onWarn; // not yet checked against the official source
  final Color danger, onDanger; // the window is closing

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
    required this.good,
    required this.onGood,
    required this.warn,
    required this.onWarn,
    required this.danger,
    required this.onDanger,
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

  /// Sand and paper. `screen` is the warm ground the whole app sits on and
  /// `card` is the sheet laid over it — the design's two-surface system, where
  /// depth comes from the paper being lighter than the table rather than from
  /// a shadow.
  ///
  /// The gradients are saturated here, not washed: they are the only strong
  /// colour on the screen, and they do the work of telling thirteen categories
  /// apart at a glance before anybody reads a word.
  static const light = AppColorsExt(
    screen: Color(0xFFDED4C0),
    card: Color(0xFFF7F4ED),
    line: Color(0x141B1712),
    line2: Color(0x241B1712),
    ink: Color(0xFF17150F),
    ink2: Color(0xFF3A342B),
    // The design's muted grey is #8A857A, which lands at 3.3:1 on sand — under
    // the 4.5:1 floor this app holds itself to and enforces in theme_test.
    // Same warm cast, taken down until it clears the bar in daylight.
    inkSoft: Color(0xFF605B50),
    fill: Color(0xFF17150F),
    onFill: Color(0xFFF7F4ED),
    onFillSoft: Color(0xFFC9BDA9),
    coralDeep: Color(0xFF8B4A31),
    sageDeep: Color(0xFF556343),
    whatsapp: Color(0xFF128C4A),
    track: Color(0xFFCFC3AC),
    good: Color(0xFF1A7F5A),
    onGood: Color(0xFFF7F4ED),
    warn: Color(0xFFE8B33C),
    onWarn: Color(0xFF17150F),
    danger: Color(0xFFB04A34),
    onDanger: Color(0xFFF7F4ED),
    chipInk: Color(0xFF17150F),
    chipInkSoft: Color(0xFF3E332B),
    chipInkFaint: Color(0xFF4E4136),
    coralA: Color(0xFFEF8B6B),
    coralB: Color(0xFFF5A98B),
    coralOn: Color(0xFF17150F),
    sageA: Color(0xFFA8D44A),
    sageB: Color(0xFFC3E05A),
    sageOn: Color(0xFF17150F),
    blueA: Color(0xFF8FB9E8),
    blueB: Color(0xFFA9CBF0),
    blueOn: Color(0xFF17150F),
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

  /// The tone that reads against a chip gradient. Ink on all three, because the
  /// gradients are light and saturated — the design puts near-black on every
  /// coloured surface and it clears 3:1 on each of the six stops.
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
    Color? good,
    Color? onGood,
    Color? warn,
    Color? onWarn,
    Color? danger,
    Color? onDanger,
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
      good: good ?? this.good,
      onGood: onGood ?? this.onGood,
      warn: warn ?? this.warn,
      onWarn: onWarn ?? this.onWarn,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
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
        good, onGood, warn, onWarn, danger, onDanger,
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
      good: c(good, other.good),
      onGood: c(onGood, other.onGood),
      warn: c(warn, other.warn),
      onWarn: c(onWarn, other.onWarn),
      danger: c(danger, other.danger),
      onDanger: c(onDanger, other.onDanger),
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

/// Two roles: a display face for numbers and headings, a body face for
/// everything else — Fraunces and Mukta, as the design specifies.
///
/// The sizes below are the design's own, down to the half-points. They run
/// smaller than the 16sp floor this file used to hold itself to, which is a
/// deliberate trade the design makes: the rupee figure gets the room instead,
/// and the supporting lines around it get out of its way. The system text-size
/// setting still scales all of it, and every screen is built to survive 200%.
class AppText {
  static const display = 'Fraunces';
  static const body = 'Mukta';

  /// Devanagari companion to [display]. Fraunces has no Devanagari coverage, so
  /// a Marathi rupee figure set in it would silently fall back to whatever the
  /// system offers and lose the serif entirely. Listing both means the Latin
  /// glyphs come from Fraunces and the Devanagari ones from Tiro — which is
  /// what makes ₹१८,००० and ₹18,000 read as the same typographic voice.
  static const displayFallback = ['Tiro Devanagari Marathi', 'Mukta'];

  /// A rupee figure. The one thing on the screen the app exists to say, so it
  /// gets the serif, the tight tracking and no line-height padding.
  ///
  /// Tracking loosens as the figure shrinks: -3 reads as confident at 84sp and
  /// as broken at 18sp, where the glyphs start colliding.
  static TextStyle money(BuildContext c, {double size = 56, Color? color}) =>
      TextStyle(
        fontFamily: display,
        fontFamilyFallback: displayFallback,
        fontSize: size,
        height: 1.02,
        fontWeight: FontWeight.w500,
        letterSpacing: size >= 48
            ? -2.4
            : size >= 30
                ? -1.2
                : -0.4,
        color: color ?? AppColors.of(c).ink,
      );

  /// Serif headings — the wordmark, section heads, category titles. Distinct
  /// from [title] because these carry the design's editorial voice rather than
  /// simply being large.
  static TextStyle serif(BuildContext c, {double size = 19, Color? color}) =>
      TextStyle(
        fontFamily: display,
        fontFamilyFallback: displayFallback,
        fontSize: size,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: color ?? AppColors.of(c).ink,
      );

  /// Screen titles.
  static TextStyle title(BuildContext c, {double size = 22, Color? color}) =>
      TextStyle(
          fontSize: size,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: color ?? AppColors.of(c).ink,
          letterSpacing: 0.1);

  /// A card's own heading — the scheme name on a list card. 15/600 in the
  /// design, sitting directly above its benefit line.
  static TextStyle heading(BuildContext c, {double size = 15, Color? color}) =>
      TextStyle(
          fontSize: size,
          height: 1.25,
          fontWeight: FontWeight.w600,
          color: color ?? AppColors.of(c).ink,
          letterSpacing: 0);

  /// Sentences the user reads to decide something.
  static TextStyle bodyText(BuildContext c, {double size = 14, Color? color}) =>
      TextStyle(
          fontSize: size,
          height: 1.45,
          color: color ?? AppColors.of(c).ink2);

  /// The muted line under a heading — a benefit, a department, a date.
  static TextStyle label(BuildContext c, {Color? color, double size = 12.5}) =>
      TextStyle(
          fontSize: size, height: 1.35, color: color ?? AppColors.of(c).inkSoft);

  /// The quietest register: counts, per-labels, the caveat under the total.
  static TextStyle micro(BuildContext c, {Color? color, double size = 11.5}) =>
      TextStyle(
          fontSize: size, height: 1.45, color: color ?? AppColors.of(c).inkSoft);
}

/// The app's only theme.
///
/// There is no dark variant. MajhaLabh is read in daylight, in a doorway or a
/// field, by people who are often reading slowly — and the design is a single
/// committed object: warm sand paper with ink on it. A dimmed translation of
/// that is a different product, not a setting.
ThemeData buildTheme() {
  const p = AppColorsExt.light;
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: p.screen,
    // Mukta covers Devanagari and Latin in one voice, so the app does not
    // change typeface halfway through a bilingual screen. Until the files are
    // dropped into fonts/ and declared in pubspec.yaml this resolves to the
    // system face, which is the correct graceful failure.
    fontFamily: AppText.body,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      primary: p.ink,
      surface: p.screen,
      brightness: Brightness.light,
    ),
    splashFactory: InkRipple.splashFactory,
    extensions: const [p],
  );
}
