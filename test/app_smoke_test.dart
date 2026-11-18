// The whole app, booted for real. Catches the things unit tests miss: a screen
// still reaching for a compile-time colour, an overflow at a large text scale,
// a route that no longer builds.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // setUp touches SharedPreferences before the first testWidgets body runs, so
  // the binding has to be up by then or that await never returns.
  TestWidgetsFlutterBinding.ensureInitialized();

  // These drive the real `app` singleton, so in-memory state would otherwise
  // leak between tests — and the app now *routes* on that state, so a leftover
  // hasSeenIntro would land the next test on the wrong screen entirely.
  // clearAllData is exactly the reset we want, and exercising it here is free.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // Parse the bundled content here, in the real async zone. Inside a
    // testWidgets body the clock is faked, and real file I/O cannot complete
    // while pumpAndSettle is driving it — the app would sit on its spinner
    // forever. load() is idempotent, so this is a no-op after the first test,
    // and on a real device the content is loaded once at startup anyway.
    await app.load();
    // resetInMemory, not clearAllData: the previous test's saves were started
    // in a fake-async zone that is gone, so awaiting a disk erase would queue
    // behind Futures that can never complete.
    app.resetInMemory();
    app.lang = 'en';
  });

  Future<void> boot(WidgetTester tester) async {
    await tester.pumpWidget(const MajhaLabhApp());
    await tester.pumpAndSettle();
  }

  /// The app opens on the welcome screen in English, with no language control
  /// on it at all — that moved to Settings and the profile screen.
  /// "Continue without an account" is the way on, and the fastest route
  /// through in a test.
  ///
  /// [language] is still named here because most callers want English and say
  /// so; anything else is set on the state, which is what the real language
  /// controls do once the user reaches them.
  Future<void> toDetails(WidgetTester tester, String language) async {
    if (language != 'English') {
      app.setLang('mr');
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(
        app.t('Continue without an account', 'खात्याशिवाय पुढे जा')));
    await tester.pumpAndSettle();
  }

  /// Fills the details form and continues into the question flow.
  ///
  /// Deliberately drives the real widgets rather than setting answers on the
  /// state: the district picker is the one place in the app where an answer is
  /// chosen on a pushed route, and that is worth exercising.
  Future<void> fillDetails(WidgetTester tester,
      {String district = 'Pune', String area = 'Village / rural area'}) async {
    // The form is taller than one screen — which is the point of PagePad's
    // scrollable mode, and the reason every tap here has to scroll first.
    Future<void> tapVisible(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tapVisible(find.text(app.t('Choose', 'निवडा')));
    await tester.enterText(find.byType(TextField).last, district);
    await tester.pumpAndSettle();
    await tapVisible(find.text(district).last);

    await tapVisible(find.text(area));
    await tapVisible(find.text(app.t('Continue', 'पुढे')));
  }

  Future<void> toOnboarding(WidgetTester tester, String language) async {
    await toDetails(tester, language);
    await fillDetails(tester);
  }

  /// Taps a label, scrolling the option list first if it has not been built yet
  /// — the options are a lazy ListView, so an answer below the fold does not
  /// exist until it is scrolled into range.
  Future<void> tapOption(WidgetTester tester, String label) async {
    final target = find.text(label);
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 120,
          scrollable: find.byType(Scrollable).first);
    } else {
      // Built is not the same as visible: a ListView builds past the bottom of
      // the viewport, so an option can be findable and still un-tappable. Every
      // tap scrolls first, or the test silently taps nothing and fails three
      // assertions later on a screen it never reached.
      await tester.ensureVisible(target);
    }
    await tester.pumpAndSettle();
    await tester.tap(target);
    // A single-answer question advances itself after a short pause. That pause
    // is a Timer, and a Timer schedules no frame of its own, so pumpAndSettle
    // alone can return before it fires — the clock has to be pushed.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  /// Brings [target] into view and taps it.
  ///
  /// [anchor] is something already on screen in the same scrolling list — it is
  /// how we find *which* list to scroll. HomeShell keeps every tab built inside
  /// an IndexedStack, so "the first Scrollable" is not reliably the one the
  /// user is looking at.
  Future<void> tapScrolled(
      WidgetTester tester, Finder target, Finder anchor) async {
    if (target.evaluate().isEmpty) {
      final list =
          find.ancestor(of: anchor, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(target, 200, scrollable: list);
    } else {
      await tester.ensureVisible(target);
    }
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  /// A 30-year-old woman in a low-income household, answered through the UI.
  ///
  /// The single-answer questions carry themselves forward — choosing *is* the
  /// answer — so only the last one, the multi-select, needs a button.
  Future<void> answerEverything(WidgetTester tester) async {
    const answers = [
      '21 – 40 years',
      'Female',
      'Below ₹21,000',
      'OBC / SBC',
      'Homemaker',
      'No',
    ];
    for (final answer in answers) {
      await tapOption(tester, answer);
      expect(find.text('Next'), findsNothing,
          reason: 'a single-answer question must not ask for a second tap');
    }
    await tapOption(tester, 'None of these');
    await tester.ensureVisible(find.text('See my schemes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See my schemes'));
    // Deliberately not pumpAndSettle: the reveal runs a ~5s sequence and then
    // hands over to the hub by itself, so settling here would scroll straight
    // past the screen under test. Two short pumps land mid-sequence.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Lets the reveal finish, then takes the way on to the hub. The reveal no
  /// longer leaves by itself: the figure stays until the person moves on.
  Future<void> reachHome(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(find.text('See my schemes'));
    await tester.pumpAndSettle();
  }

  testWidgets('boots onto the welcome screen', (tester) async {
      await boot(tester);
      // English, and no language control: the first screen says what the app
      // is before it asks anything, including which language to say it in.
      expect(find.text('MajhaLabh'), findsOneWidget);
      expect(find.text('माझा लाभ'), findsOneWidget,
          reason: 'the Devanagari name belongs to the wordmark, not to a '
              'language setting');
      expect(find.text('Find what is already yours.'), findsOneWidget);
      expect(find.text('EN'), findsNothing,
          reason: 'no language toggle on the welcome screen');
      expect(find.text('मर'), findsNothing);

      // Both doors, and neither hidden behind the other.
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('Continue without an account'), findsOneWidget,
          reason: 'the app must be enterable without an account, always');
      expect(tester.takeException(), isNull);
    });

  testWidgets('welcome → details → onboarding', (tester) async {
      await boot(tester);

      // Marathi is still a whole app, not a veneer: once the language is
      // switched, every screen from the welcome onwards is in it.
      app.setLang('mr');
      await tester.pumpAndSettle();
      expect(find.text('खात्याशिवाय पुढे जा'), findsOneWidget);
      expect(find.text('जे आधीच तुमचं आहे ते शोधा.'), findsOneWidget);

      await tester.tap(find.text('खात्याशिवाय पुढे जा'));
      await tester.pumpAndSettle();

      // The details form, and the promise it exists to make.
      expect(find.text('तुमची माहिती'), findsOneWidget);
      expect(find.text('ही माहिती तुमच्या फोनवरच राहते.'), findsOneWidget);
      expect(find.textContaining('OTP'), findsOneWidget,
          reason: 'the "we never ask for an OTP" promise must be on this '
              'screen — it is what separates this from a phishing app');

      await fillDetails(tester, district: 'पुणे', area: 'गाव / ग्रामीण भाग');
      expect(find.text('तुमचं वय किती आहे?'), findsOneWidget);
      expect(tester.takeException(), isNull);
  });

  testWidgets('the welcome screen carries the trust beats and lets you in',
      (tester) async {
    await boot(tester);

    // The two claims the whole design rests on, said before anything is asked.
    expect(find.text('Nothing leaves this phone'), findsOneWidget);
    expect(find.text('Works offline'), findsOneWidget);
    expect(find.textContaining('never required'), findsOneWidget,
        reason: 'the screen must say in words that signing in is optional');

    // Google is offered, but no provider is wired into this build, so tapping
    // it must explain itself rather than dead-end or throw.
    expect(find.text('Sign in with Google'), findsOneWidget);
    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Your details'), findsNothing,
        reason: 'a failed sign-in must not carry the user forward');
    expect(find.textContaining('not set up'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Continue without an account'));
    await tester.pumpAndSettle();
    expect(find.text('Your details'), findsOneWidget);
    expect(app.hasSeenIntro, isTrue);

    await fillDetails(tester);
    expect(find.text('What is your age?'), findsOneWidget);
  });

  testWidgets('answering everything reaches the reveal, then home',
      (tester) async {
    await boot(tester);
    await toOnboarding(tester, 'English');
    await answerEverything(tester);

    expect(find.text('You may be entitled to'), findsOneWidget);
    expect(app.eligible, isNotEmpty);

    await reachHome(tester);

    // The hub: wordmark, the figure, and the bottom navigation.
    expect(find.text('MajhaLabh'), findsOneWidget);
    expect(find.text('Schemes'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a scheme detail answers the questions that matter',
      (tester) async {
    await boot(tester);
    await toOnboarding(tester, 'English');
    await answerEverything(tester);
    await reachHome(tester);

    // The entitlement card owns the top of the hub now — the total, the three
    // kinds of money and the caveat — so the first scheme card starts below
    // the fold on a test-sized screen.
    await tapScrolled(
        tester, find.text('Ladki Bahin Yojana'), find.text('MajhaLabh'));

    expect(find.text('Are you eligible?'), findsOneWidget);
    expect(find.text('You meet every condition.'), findsOneWidget);
    expect(find.text('Papers you need'), findsOneWidget);
    expect(find.text('How to apply'), findsOneWidget);
    expect(find.text('Where are you with this?'), findsOneWidget);
    // Rule 2: the receipt is shown, not buried — and it admits what we haven't
    // checked.
    expect(find.text('How do you know this is real?'), findsOneWidget);
    expect(find.textContaining('has not yet been re-checked'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Ticking a paper sticks, and the count follows it.
    expect(find.text('You have 0 of 2.'), findsOneWidget);
    await tapScrolled(
        tester, find.text('Aadhaar card'), find.text('Papers you need'));
    expect(app.hasDocument('aadhaar'), isTrue);
    expect(find.text('You have 1 of 2.'), findsOneWidget);
  });

  testWidgets('settings offers language and the erase control — and no theme',
      (tester) async {
    await boot(tester);
    await toOnboarding(tester, 'English');
    await answerEverything(tester);
    await reachHome(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    // The app has one theme by design, so there is nothing here to pick.
    expect(find.text('Appearance'), findsNothing);
    expect(find.text('Dark'), findsNothing,
        reason: 'dark mode was removed — no control may still offer it');
    expect(tester.takeException(), isNull);

    // And the erase control is reachable and says what it does.
    await tapScrolled(tester, find.text('Delete all my data'),
        find.text('Language'));
    expect(find.text('Delete everything?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('survives a 360x640 screen at 200% text scale', (tester) async {
    // The brief's floor: a cheap phone, and a user who has turned text up.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    // Set on the dispatcher, not in a MediaQuery above the app: MaterialApp
    // builds its own MediaQuery from the view and would overwrite ours.
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> tapAt(String label, String screen) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: '$screen broke at 200% text scale');
    }

    await boot(tester);
    expect(tester.takeException(), isNull,
        reason: 'the welcome screen broke at 200% text scale');

    await tapAt('Continue without an account', 'the details form');

    // The details form is the longest single screen in the app — a text field,
    // a picker and a chip row — so it is the one most likely to overflow once
    // someone turns their text up.
    expect(find.text('Your details'), findsOneWidget);
    await fillDetails(tester);
    expect(tester.takeException(), isNull,
        reason: 'the details form broke at 200% text scale');

    // The first option, deliberately: at this text size only a couple fit, and
    // the rest are scrolled out of the lazily-built list. That the options
    // scroll is the correct behaviour — what must not happen is an overflow.
    //
    // There is no Next to tap: choosing carries you to the next question.
    await tapAt('Under 18', 'the second question');
    expect(find.text('Your gender'), findsOneWidget,
        reason: 'the answer should have carried the user forward on its own');
    await tapAt('Female', 'the third question');
    expect(tester.takeException(), isNull);
  });
}
