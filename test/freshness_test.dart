// Covers the two rules that let the app tell the truth as the calendar moves
// without anyone editing content: a closed application window is never offered
// as a claim, and confidence in a verified figure decays on its own.
//
// Every test freezes the clock. A test that aged with the real calendar would
// pass today and start failing on its own six months from now, which is the
// exact failure these rules exist to prevent.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/models.dart';
import 'package:majhalabh/screens/detail_screen.dart';
import 'package:majhalabh/screens/reveal_screen.dart';
import 'package:majhalabh/theme.dart';
import 'package:majhalabh/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scheme_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final today = DateTime(2026, 8, 9);

  AppState stateOn(DateTime day, List<Map<String, dynamic>> schemes) =>
      AppState()
        ..clockOverride = day
        ..schemes = schemes.map(Scheme.fromJson).toList();

  group('a shut application window', () {
    test('the deadline day itself still counts as open', () {
      final s = Scheme.fromJson(
          schemeJson(id: 'x', applicationDeadline: '2026-08-09'));
      expect(s.isExpiredOn(today), isFalse,
          reason: 'the last date to apply is a date you can still apply on');
      expect(s.isExpiredOn(DateTime(2026, 8, 10)), isTrue);
    });

    test('the time of day never decides it', () {
      final s = Scheme.fromJson(
          schemeJson(id: 'x', applicationDeadline: '2026-08-09'));
      // A phone set to a different timezone must not shut the window early.
      expect(s.isExpiredOn(DateTime(2026, 8, 9, 23, 59)), isFalse);
      expect(s.isExpiredOn(DateTime(2026, 8, 9, 0, 1)), isFalse);
    });

    test('an open-ended scheme never expires', () {
      final s = Scheme.fromJson(schemeJson(id: 'x'));
      expect(s.isExpiredOn(DateTime(2099, 1, 1)), isFalse);
      expect(s.daysLeftOn(today), isNull);
    });

    test('it is dropped from the eligible list and from the total', () {
      final app = stateOn(today, [
        schemeJson(id: 'open', annualValueINR: 18000),
        schemeJson(
            id: 'shut', annualValueINR: 40000, applicationDeadline: '2026-03-01'),
      ]);
      app.computeEligible();

      expect(app.eligible.map((s) => s.id), ['open']);
      expect(app.yearlyTotal, 18000,
          reason: 'money from a window that has shut is not money');
    });

    test('it is never called a near miss', () {
      final app = stateOn(today, [
        schemeJson(
          id: 'shut',
          applicationDeadline: '2026-03-01',
          eligibility: {
            'gender': ['female']
          },
        ),
      ]);
      // Answer everything so onboardingComplete can be true, then miss by one.
      app.questions = [
        Question('q', 'gender', 'single', const {'en': 'Gender', 'mr': 'लिंग'}, [
          Option('female', const {'en': 'Woman', 'mr': 'महिला'}),
          Option('male', const {'en': 'Man', 'mr': 'पुरुष'}),
        ]),
      ];
      app.profile['gender'] = 'male';

      expect(app.nearMisses, isEmpty,
          reason: 'telling someone they nearly qualified for a closed scheme '
              'sends them to an office for nothing');
    });

    test('it stays browsable, but sinks below what you can still act on', () {
      final app = stateOn(today, [
        schemeJson(id: 'shut', applicationDeadline: '2026-03-01'),
        schemeJson(id: 'open'),
      ]);
      expect(app.inCategory('women').map((s) => s.id), ['open', 'shut'],
          reason: 'someone who heard the name deserves to find it and be told '
              'it closed, rather than wonder if the app simply lacks it');
    });

    test('isEligible says no, but the rules still say the person matched', () {
      final app = stateOn(today, [
        schemeJson(id: 'shut', applicationDeadline: '2026-03-01'),
      ]);
      final s = app.schemes.single;
      expect(app.isEligible(s), isFalse);
      expect(app.matchesRules(s), isTrue,
          reason: 'the detail screen still ticks the criteria they met');
    });

    test('a closed scheme drops out of the saved total', () {
      final app = stateOn(today, [
        schemeJson(id: 'shut', annualValueINR: 40000, applicationDeadline: '2026-03-01'),
        schemeJson(id: 'open', annualValueINR: 18000),
      ]);
      app.active.saved.addAll(['shut', 'open']);

      expect(app.savedSchemes.length, 2, reason: 'both stay in the list');
      expect(app.savedYearlyTotal, 18000,
          reason: 'but only the open one is money they can still claim');
    });
  });

  group('closing soon', () {
    test('is true inside thirty days and false outside', () {
      Scheme on(String date) =>
          Scheme.fromJson(schemeJson(id: 'x', applicationDeadline: date));

      expect(on('2026-09-08').isClosingSoonOn(today), isTrue, reason: '30 days');
      expect(on('2026-09-09').isClosingSoonOn(today), isFalse, reason: '31 days');
      expect(on('2026-08-09').isClosingSoonOn(today), isTrue, reason: 'today');
      expect(on('2026-08-08').isClosingSoonOn(today), isFalse,
          reason: 'already shut, which is a different thing to say');
    });
  });

  group('a verified date ages', () {
    Freshness freshnessAfter(int days) => Scheme.fromJson(schemeJson(
          id: 'x',
          lastVerified:
              today.subtract(Duration(days: days)).toIso8601String().split('T').first,
        )).freshnessOn(today);

    test('never checked is stale', () {
      expect(Scheme.fromJson(schemeJson(id: 'x')).freshnessOn(today),
          Freshness.stale);
    });

    test('fresh for six months, then ageing, then stale', () {
      expect(freshnessAfter(0), Freshness.fresh);
      expect(freshnessAfter(183), Freshness.fresh);
      expect(freshnessAfter(184), Freshness.ageing);
      expect(freshnessAfter(365), Freshness.ageing);
      expect(freshnessAfter(366), Freshness.stale,
          reason: 'both budgets have passed — assume the figure moved');
    });

    test('a date in the future is a content bug, not a fresher check', () {
      final s = Scheme.fromJson(
          schemeJson(id: 'x', lastVerified: '2027-01-01'));
      expect(s.freshnessOn(today), Freshness.stale);
    });

    test('the same content grows stale on its own as the clock moves', () {
      final s = Scheme.fromJson(
          schemeJson(id: 'x', lastVerified: '2026-08-01'));
      expect(s.freshnessOn(DateTime(2026, 8, 9)), Freshness.fresh);
      expect(s.freshnessOn(DateTime(2027, 3, 1)), Freshness.ageing);
      expect(s.freshnessOn(DateTime(2028, 1, 1)), Freshness.stale,
          reason: 'nobody had to remember to downgrade it');
    });
  });

  group('the headline total', () {
    test('is flagged unverified while any figure behind it is unchecked', () {
      final app = stateOn(today, [
        schemeJson(id: 'checked', lastVerified: '2026-08-01'),
        schemeJson(id: 'never'),
      ]);
      app.computeEligible();
      expect(app.eligibleTotalIsUnverified, isTrue);
    });

    test('is clean once every recurring figure is freshly checked', () {
      final app = stateOn(today, [
        schemeJson(id: 'checked', lastVerified: '2026-08-01'),
        // A one-time grant is not part of the yearly figure, so its age
        // cannot make that figure look untrustworthy.
        schemeJson(id: 'grant', benefitType: 'oneTime', annualValueINR: null),
      ]);
      app.computeEligible();
      expect(app.eligibleTotalIsUnverified, isFalse);
    });
  });

  // The rules above are only worth having if they reach the screen. These drive
  // the real `app` singleton, because that is what the widgets read.
  group('what the user is actually shown', () {
    setUp(() {
      app.clockOverride = today;
      app.lang = 'en';
    });
    tearDown(() => app.clockOverride = null);

    Future<void> pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(body: child),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('a closed window says so instead of naming a date to aim for',
        (tester) async {
      final shut = Scheme.fromJson(
          schemeJson(id: 'shut', applicationDeadline: '2026-03-01'));
      await pump(tester, DetailScreen(scheme: shut));

      expect(find.textContaining('Applications closed on'), findsOneWidget);
      expect(find.textContaining('Last date to apply'), findsNothing,
          reason: 'a shut window must never read like one still ahead');
    });

    testWidgets('a window still open keeps its plain date', (tester) async {
      final open = Scheme.fromJson(
          schemeJson(id: 'open', applicationDeadline: '2026-12-31'));
      await pump(tester, DetailScreen(scheme: open));

      expect(find.textContaining('Last date to apply'), findsOneWidget);
      expect(find.textContaining('Applications closed'), findsNothing);
    });

    testWidgets('a deadline inside a month counts the days down',
        (tester) async {
      final soon = Scheme.fromJson(
          schemeJson(id: 'soon', applicationDeadline: '2026-08-19'));
      await pump(tester, DetailScreen(scheme: soon));

      expect(find.textContaining('That is 10 days away'), findsOneWidget);
    });

    testWidgets('the receipt ages instead of ticking forever', (tester) async {
      Future<void> withVerified(String? date) async {
        await pump(
            tester,
            DetailScreen(
                scheme: Scheme.fromJson(
                    schemeJson(id: 'x', lastVerified: date))));
      }

      await withVerified('2026-08-01');
      expect(find.textContaining('Last checked against the official site on'),
          findsOneWidget);

      await withVerified('2026-01-01'); // 220 days — ageing
      expect(find.textContaining('over six months ago'), findsOneWidget);

      await withVerified('2024-01-01'); // well over a year — stale
      expect(find.textContaining('more than a year ago'), findsOneWidget);

      await withVerified(null);
      expect(find.textContaining('has not yet been re-checked'), findsOneWidget);
    });

    testWidgets('the unverified caveat fits a cheap phone at 200% text',
        (tester) async {
      // The caveat is the longest sentence on the app's most important screen,
      // and it only appears when the figures are unchecked — which today is
      // always. The brief's floor is a 360x640 phone with the text turned up.
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      app.schemes = [Scheme.fromJson(schemeJson(id: 'x'))];
      app.computeEligible();
      expect(app.eligibleTotalIsUnverified, isTrue);

      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const RevealScreen(),
      ));
      // The count-up is armed by a post-frame Future.delayed, which schedules
      // no frame of its own — pumpAndSettle would return with it still pending.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull,
          reason: 'the reveal screen overflowed at 200% text scale');
      expect(find.textContaining('have not been checked against the official'),
          findsOneWidget);
    });

    testWidgets('a card never says "you qualify" for a shut window',
        (tester) async {
      final shut = Scheme.fromJson(
          schemeJson(id: 'shut', applicationDeadline: '2026-03-01'));
      await pump(tester, SchemeCard(scheme: shut, onTap: () {}, showEligible: true));

      expect(find.text('Applications closed'), findsOneWidget);
      expect(find.text('You qualify'), findsNothing,
          reason: 'the caller asked for the badge, but the window has shut — '
              'the card must refuse rather than trust it');
    });
  });
}
