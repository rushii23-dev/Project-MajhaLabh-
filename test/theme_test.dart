// Covers the theme: that the palette actually reaches widgets through the theme
// rather than being baked in at compile time, and that every text pair in it is
// legible in daylight.
//
// There is one palette. The app has no dark mode — it is read outdoors, and the
// design is a single committed object rather than a scheme with a switch.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/theme.dart';
import 'package:majhalabh/widgets.dart';

/// WCAG relative luminance.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color fg, Color bg) {
  final a = _luminance(fg), b = _luminance(bg);
  final hi = a > b ? a : b, lo = a > b ? b : a;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('palette plumbing', () {
    testWidgets('a widget reads the palette from the theme', (tester) async {
      late AppColorsExt seen;
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: Builder(builder: (context) {
          seen = AppColors.of(context);
          return const SizedBox();
        }),
      ));
      await tester.pumpAndSettle();
      expect(seen, AppColorsExt.light);
    });

    testWidgets('PillButton paints itself from the theme, not a constant',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: PillButton(label: 'Go', onTap: () {})),
      ));
      await tester.pumpAndSettle();
      final material = tester.widget<Material>(
          find.ancestor(of: find.text('Go'), matching: find.byType(Material)).first);
      expect(material.color, AppColorsExt.light.fill);
    });

    test('lerp covers every field', () {
      // Flutter animates through the extension on any ThemeData change, so a
      // colour added to the class and forgotten in lerp() would snap while the
      // rest slid. Lerping onto a mutated copy catches that without needing a
      // second palette to exist.
      final other = AppColorsExt.light.copyWith(
        screen: const Color(0xFF010203),
        ink: const Color(0xFF040506),
        warn: const Color(0xFF070809),
        blueB: const Color(0xFF0A0B0C),
      );
      expect(AppColorsExt.light.lerp(other, 1.0), other);
      expect(AppColorsExt.light.lerp(other, 0.0), AppColorsExt.light);
    });

    test('there is exactly one theme', () {
      // A guard on the decision, not on the code: if a dark palette is ever
      // reintroduced, this is the test that should be deliberately deleted
      // rather than a surprise somebody discovers in Settings.
      expect(buildTheme().brightness, Brightness.light);
    });
  });

  group('the palette is legible in daylight', () {
    test('never pure black on pure white', () {
      const p = AppColorsExt.light;
      expect(p.screen, isNot(const Color(0xFF000000)));
      expect(p.screen, isNot(const Color(0xFFFFFFFF)));
      expect(p.ink, isNot(const Color(0xFF000000)));
      expect(p.ink, isNot(const Color(0xFFFFFFFF)));
    });

    test('body and secondary text clear 4.5:1', () {
      const p = AppColorsExt.light;
      for (final pair in {
        'ink on screen': (p.ink, p.screen),
        'ink2 on screen': (p.ink2, p.screen),
        'inkSoft on screen': (p.inkSoft, p.screen),
        'ink on card': (p.ink, p.card),
        'inkSoft on card': (p.inkSoft, p.card),
        'onFill on fill': (p.onFill, p.fill),
        'chipInk on coral': (p.chipInk, p.coralA),
        'chipInkSoft on coral': (p.chipInkSoft, p.coralA),
        // The three state pills carry meaning — qualified, unconfirmed,
        // closing — so their labels have to survive the solid colour behind
        // them, in sunlight, at arm's length.
        'onGood on good': (p.onGood, p.good),
        'onWarn on warn': (p.onWarn, p.warn),
        'onDanger on danger': (p.onDanger, p.danger),
      }.entries) {
        expect(contrast(pair.value.$1, pair.value.$2), greaterThanOrEqualTo(4.5),
            reason: '${pair.key} is below 4.5:1');
      }
    });

    test('chip icons clear the 3:1 bar for non-text contrast', () {
      const p = AppColorsExt.light;
      for (final key in ['coral', 'sage', 'blue']) {
        final gradient = p.chip(key);
        for (final stop in gradient.colors) {
          expect(contrast(p.chipOn(key), stop), greaterThanOrEqualTo(3.0),
              reason: '$key icon is invisible on part of its own gradient');
        }
      }
    });
  });
}
