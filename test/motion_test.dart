// Covers the two places where movement carries meaning rather than decoration:
// an answer that carries you forward on its own, and the reveal sequence.
//
// The rule both are tested against is the same one: an animation may never be
// the reason somebody has to wait.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/screens/onboarding_screen.dart';
import 'package:majhalabh/screens/reveal_screen.dart';
import 'package:majhalabh/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // Parsed here, in the real async zone — inside a testWidgets body the clock
    // is faked and rootBundle reads never complete.
    await app.load();
    app.resetInMemory();
    app.lang = 'en';
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
        MaterialApp(theme: buildTheme(), home: child));
    await tester.pumpAndSettle();
  }

  /// Taps an option and waits out the confirm pause.
  ///
  /// The pause is a Timer, and a Timer schedules no frame of its own, so
  /// pumpAndSettle alone can return before it has fired. The clock has to be
  /// advanced deliberately.
  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  group('answering carries you forward', () {
    testWidgets('a single-answer question has no Next button at all',
        (tester) async {
      await pump(tester, const OnboardingScreen());

      expect(find.text('What is your age?'), findsOneWidget);
      expect(find.text('Next'), findsNothing,
          reason: 'choosing is the answer — a second tap to confirm it is a '
              'tap that helps nobody');
    });

    testWidgets('choosing an option moves to the next question', (tester) async {
      await pump(tester, const OnboardingScreen());

      await choose(tester, '21 – 40 years');

      expect(find.text('Your gender'), findsOneWidget);
      expect(app.profile['ageBand'], '21to40');
    });

    testWidgets('the answer is visible for a beat before the question changes',
        (tester) async {
      await pump(tester, const OnboardingScreen());
      await tester.tap(find.text('21 – 40 years'));

      // Immediately after the tap the old question is still on screen. That
      // pause is what tells someone their tap landed.
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('What is your age?'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Your gender'), findsOneWidget);
    });

    testWidgets('a double tap does not skip a question', (tester) async {
      await pump(tester, const OnboardingScreen());

      await tester.tap(find.text('21 – 40 years'));
      await tester.pump(const Duration(milliseconds: 40));
      // An impatient second tap, before the first has resolved.
      await tester.tap(find.text('21 – 40 years'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text('Your gender'), findsOneWidget,
          reason: 'two taps must not carry someone two questions on, past a '
              'question they never answered');
    });

    testWidgets('the multi-select question keeps its button', (tester) async {
      await pump(tester, const OnboardingScreen());

      // Walk to the last question by choosing the first option each time.
      for (final answer in [
        '21 – 40 years',
        'Female',
        'Below ₹21,000',
        'OBC / SBC',
        'Homemaker',
        'No',
      ]) {
        await choose(tester, answer);
      }

      expect(find.textContaining('Do any of these apply'), findsOneWidget);
      expect(find.text('See my schemes'), findsOneWidget,
          reason: 'the app cannot know when you have finished choosing on a '
              'multi-select, so this one still needs a button');

      // And choosing must not carry you off it mid-selection.
      await tester.tap(find.text('Widow / single woman'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Do any of these apply'), findsOneWidget);
    });
  });

  group('the reveal sequence', () {
    testWidgets('the way on is live from the first frame', (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: buildTheme(), home: const RevealScreen()));
      await tester.pump(); // one frame only — the sequence has not started

      expect(find.text('See my schemes'), findsOneWidget,
          reason: 'no animation in this app may hold somebody up');
      expect(find.text('Tap anywhere to skip'), findsOneWidget,
          reason: 'the whole screen is the skip target, and says so');

      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pumpAndSettle();
    });

    testWidgets('the figure lands on the real total, not near it',
        (tester) async {
      app.profile['gender'] = 'female';
      app.profile['ageBand'] = '21to40';
      app.profile['incomeBand'] = 'below21k';
      app.computeEligible();

      await tester.pumpWidget(MaterialApp(
          theme: buildTheme(), home: const RevealScreen()));
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pumpAndSettle();

      // More than once on purpose: the hero states the total, and the
      // breakdown tile beneath restates it as the recurring-cash share. When
      // there are no one-time or cover schemes the two are the same figure.
      expect(find.text(app.rupees(app.yearlyTotal)), findsAtLeastNWidgets(1));
    });

    testWidgets('reduced motion goes straight to the finished figure',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

      app.computeEligible();
      await tester.pumpWidget(MaterialApp(
          theme: buildTheme(), home: const RevealScreen()));
      await tester.pump();

      expect(find.text(app.rupees(app.yearlyTotal)), findsAtLeastNWidgets(1),
          reason: 'with animation off there is no count-up to watch, so the '
              'answer must already be there');
      expect(tester.takeException(), isNull);
    });
  });
}
