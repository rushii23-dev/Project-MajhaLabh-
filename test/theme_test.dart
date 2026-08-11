// Covers the theme refactor: that the palette actually reaches widgets through
// the theme (rather than being baked in at compile time), and that dark mode is
// a readable translation of the identity rather than an inversion of it.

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
    testWidgets('a widget reads the palette of whichever theme wraps it',
        (tester) async {
      late AppColorsExt seen;
      Future<void> pump(Brightness b) async {
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(b),
          home: Builder(builder: (context) {
            seen = AppColors.of(context);
            return const SizedBox();
          }),
        ));
        // MaterialApp animates between themes, so a bare pump would catch the
        // palette mid-lerp.
        await tester.pumpAndSettle();
      }

      await pump(Brightness.light);
      expect(seen, AppColorsExt.light);

      await pump(Brightness.dark);
      expect(seen, AppColorsExt.dark,
          reason: 'the palette did not follow the theme — something is still '
              'reading a compile-time constant');
    });

    testWidgets('PillButton paints itself from the theme, not a constant',
        (tester) async {
      Future<Color> fillOf(Brightness b) async {
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(b),
          home: Scaffold(
            body: PillButton(label: 'Go', onTap: () {}),
          ),
        ));
        await tester.pumpAndSettle();
        final material = tester.widget<Material>(
            find.ancestor(of: find.text('Go'), matching: find.byType(Material)).first);
        return material.color!;
      }

      expect(await fillOf(Brightness.light), AppColorsExt.light.fill);
      expect(await fillOf(Brightness.dark), AppColorsExt.dark.fill);
    });

    test('lerp covers every field', () {
      // If someone adds a colour to the class and forgets it in lerp(), the
      // result at t=1 will still hold the light value and this fails.
      expect(AppColorsExt.light.lerp(AppColorsExt.dark, 1.0), AppColorsExt.dark);
      expect(AppColorsExt.dark.lerp(AppColorsExt.light, 1.0), AppColorsExt.light);
      expect(AppColorsExt.light.lerp(AppColorsExt.dark, 0.0), AppColorsExt.light);
    });

    test('light and dark are genuinely different', () {
      expect(AppColorsExt.light, isNot(AppColorsExt.dark));
    });
  });

  group('dark mode is a translation, not an inversion', () {
    test('never pure black on pure white', () {
      for (final p in [AppColorsExt.light, AppColorsExt.dark]) {
        expect(p.screen, isNot(const Color(0xFF000000)));
        expect(p.screen, isNot(const Color(0xFFFFFFFF)));
        expect(p.ink, isNot(const Color(0xFF000000)));
        expect(p.ink, isNot(const Color(0xFFFFFFFF)));
      }
    });

    test('body and secondary text clear 4.5:1 in both themes', () {
      for (final entry in {
        'light': AppColorsExt.light,
        'dark': AppColorsExt.dark,
      }.entries) {
        final p = entry.value;
        for (final pair in {
          'ink on screen': (p.ink, p.screen),
          'ink2 on screen': (p.ink2, p.screen),
          'inkSoft on screen': (p.inkSoft, p.screen),
          'ink on card': (p.ink, p.card),
          'inkSoft on card': (p.inkSoft, p.card),
          'onFill on fill': (p.onFill, p.fill),
          'chipInk on coral': (p.chipInk, p.coralA),
          'chipInkSoft on coral': (p.chipInkSoft, p.coralA),
        }.entries) {
          expect(contrast(pair.value.$1, pair.value.$2), greaterThanOrEqualTo(4.5),
              reason: '${entry.key}: ${pair.key} is below 4.5:1');
        }
      }
    });

    test('chip icons clear the 3:1 bar for non-text contrast', () {
      for (final p in [AppColorsExt.light, AppColorsExt.dark]) {
        for (final key in ['coral', 'sage', 'blue']) {
          final gradient = p.chip(key);
          for (final stop in gradient.colors) {
            expect(contrast(p.chipOn(key), stop), greaterThanOrEqualTo(3.0),
                reason: '$key icon is invisible on part of its own gradient');
          }
        }
      }
    });
  });
}
