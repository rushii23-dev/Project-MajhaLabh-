// The scheme card has to survive the two things that squeeze it hardest at
// once: a narrow phone and a user who has turned their system text up.
//
// It used to measure itself with an IntrinsicHeight, so that the coloured rail
// down its left edge could stretch to the card's full height. The money column
// contains a FittedBox, and a FittedBox reports the intrinsic height of its
// *unscaled* child — so the row was measured a little shorter than it actually
// painted, and every card on the home screen bled a pixel or two past its own
// bottom edge. The rail is painted behind the content now, and nothing asks
// the card how tall it thinks it is.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/models.dart';
import 'package:majhalabh/theme.dart';
import 'package:majhalabh/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scheme_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() => app.schemes = []);

  /// Renders one card on a [width]-wide phone under [textScale], and returns
  /// whatever the framework threw while laying it out.
  ///
  /// The card goes in a ListView because that is where it lives in the app —
  /// a card is free to be taller than the screen there, and the question this
  /// file asks is only ever whether it paints past *its own* edge.
  Future<Object?> renderCard(
    WidgetTester tester, {
    required double width,
    required double textScale,
    required Map<String, dynamic> scheme,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    app.schemes = [Scheme.fromJson(scheme)];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                SchemeCard(
                  scheme: Scheme.fromJson(scheme),
                  onTap: () {},
                  showEligible: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return tester.takeException();
  }

  testWidgets('does not overflow on a narrow phone', (tester) async {
    final thrown = await renderCard(
      tester,
      width: 320,
      textScale: 1,
      scheme: schemeJson(id: 'Mukhyamantri Majhi Ladki Bahin Yojana'),
    );
    expect(thrown, isNull);
  });

  testWidgets('does not overflow at 200% text with a six-figure amount',
      (tester) async {
    final thrown = await renderCard(
      tester,
      width: 320,
      textScale: 2,
      scheme: schemeJson(
        id: 'Pradhan Mantri Awas Yojana Gramin',
        benefitType: 'oneTime',
        annualValueINR: null,
        oneTimeValueINR: 120000,
      ),
    );
    expect(thrown, isNull,
        reason: 'the figure is allowed to scale down; the card is not '
            'allowed to bleed past its own edge');
  });

  testWidgets('a closed scheme still lays out', (tester) async {
    // No rail on a closed card, which is the other branch of the layout.
    final thrown = await renderCard(
      tester,
      width: 320,
      textScale: 1.6,
      scheme: schemeJson(id: 'Closed scheme', applicationDeadline: '2020-01-01'),
    );
    expect(thrown, isNull);
  });
}
