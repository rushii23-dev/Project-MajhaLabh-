// Covers the eligibility engine and the load-time status filter — the two
// pieces of logic that decide what a user is told they are owed.

import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/models.dart';
import 'package:majhalabh/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scheme_fixture.dart';

void main() {
  // The persistence tests call load(), which reads the bundled content through
  // rootBundle — that needs the binding up, or the read never completes.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  AppState stateWith(List<Map<String, dynamic>> schemes) =>
      AppState()..schemes = schemes.map(Scheme.fromJson).toList();

  group('eligibility engine', () {
    test('a scheme with no rules matches everyone', () {
      final app = stateWith([schemeJson(id: 'open')]);
      app.computeEligible();
      expect(app.eligible.map((s) => s.id), ['open']);
    });

    test('every single-value rule must pass — they AND together', () {
      final app = stateWith([
        schemeJson(id: 'strict', eligibility: {
          'gender': ['female'],
          'ageBand': ['21to40'],
        })
      ]);

      app.profile['gender'] = 'female';
      app.computeEligible();
      expect(app.eligible, isEmpty, reason: 'ageBand was never answered');

      app.profile['ageBand'] = '41to64';
      app.computeEligible();
      expect(app.eligible, isEmpty, reason: 'ageBand is outside the rule');

      app.profile['ageBand'] = '21to40';
      app.computeEligible();
      expect(app.eligible.map((s) => s.id), ['strict']);
    });

    test('situations OR together — one selection is enough', () {
      final app = stateWith([
        schemeJson(id: 'support', eligibility: {
          'situations': ['widow', 'disability'],
        })
      ]);

      app.profile['situations'] = <String>['kacchaHouse'];
      app.computeEligible();
      expect(app.eligible, isEmpty);

      app.profile['situations'] = <String>['kacchaHouse', 'disability'];
      app.computeEligible();
      expect(app.eligible.map((s) => s.id), ['support']);
    });

    test('an unanswered situations question matches nothing that needs one', () {
      final app = stateWith([
        schemeJson(id: 'support', eligibility: {
          'situations': ['widow'],
        })
      ]);
      app.computeEligible();
      expect(app.eligible, isEmpty);
    });
  });

  group('the reveal figure', () {
    test('sums recurring cash only, and sorts it to the top', () {
      final app = stateWith([
        schemeJson(id: 'house', benefitType: 'oneTime', annualValueINR: null),
        schemeJson(id: 'small', annualValueINR: 2700),
        schemeJson(id: 'health', benefitType: 'cover', annualValueINR: null),
        schemeJson(id: 'big', annualValueINR: 18000),
      ]);
      app.computeEligible();

      expect(app.yearlyTotal, 20700,
          reason: 'one-time and cover benefits must not inflate the headline');
      expect(app.eligible.map((s) => s.id).take(2), ['big', 'small'],
          reason: 'recurring cash first, largest first');
      expect(app.cashSchemes.map((s) => s.id), ['big', 'small']);
      expect(app.otherBenefits.length, 2);
    });

    test('the three kinds of money are counted apart, never summed', () {
      final app = stateWith([
        schemeJson(id: 'pension', annualValueINR: 18000),
        schemeJson(
            id: 'house',
            benefitType: 'oneTime',
            annualValueINR: null,
            oneTimeValueINR: 132000),
        schemeJson(
            id: 'ayushman',
            benefitType: 'cover',
            annualValueINR: null,
            coverValueINR: 500000),
      ]);
      app.computeEligible();

      expect(app.yearlyTotal, 18000,
          reason: 'the headline is recurring cash and nothing else');
      expect(app.oneTimeTotal, 132000);
      expect(app.coverTotal, 500000);

      // The bug this exists to prevent: a single figure of 650,000 that reads
      // as income when ₹18,000 is what actually arrives in the bank.
      expect(app.moneyBreakdown.map((r) => r.$2), [18000, 132000, 500000]);
      expect(app.moneyBreakdown.map((r) => r.$1),
          ['recurring', 'oneTime', 'cover']);
    });
  });

  group('status', () {
    test('an unknown status parses as unverified, so a typo hides a scheme', () {
      expect(SchemeStatus.parse('actve'), SchemeStatus.unverified);
      expect(SchemeStatus.parse(null), SchemeStatus.unverified);
      expect(SchemeStatus.parse('active'), SchemeStatus.active);
    });

    test('a scheme with no lastVerified admits it', () {
      final s = Scheme.fromJson(schemeJson(id: 'x'));
      expect(s.isUnverifiedDate, isTrue);
    });
  });

  group('formatting', () {
    test('groups rupees the Indian way and localises the digits', () {
      final app = AppState()..lang = 'en';
      expect(app.rupees(28500), '₹28,500');
      expect(app.rupees(500000), '₹5,00,000');
      expect(app.rupees(0), '₹0');

      app.lang = 'mr';
      expect(app.rupees(18000), '₹१८,०००');
    });

    test('reads a date out the way someone would say it', () {
      final app = AppState()..lang = 'en';
      expect(app.formatDate(DateTime(2026, 8, 8)), '8 August 2026');
      app.lang = 'mr';
      expect(app.formatDate(DateTime(2026, 8, 8)), '८ ऑगस्ट २०२६');
    });
  });

  group('shortlist, statuses and papers', () {
    test('saving is per profile, and marking progress implies saving', () {
      final app = stateWith([schemeJson(id: 'a'), schemeJson(id: 'b')]);

      app.toggleSaved('a');
      expect(app.isSaved('a'), isTrue);
      expect(app.savedSchemes.map((s) => s.id), ['a']);
      expect(app.savedYearlyTotal, 12000);

      // Setting a status on an unsaved scheme shortlists it too — you don't
      // track something you don't care about.
      app.setStatus('b', ApplicationStatus.applied);
      expect(app.isSaved('b'), isTrue);
      expect(app.statusOf('b'), ApplicationStatus.applied);

      app.toggleSaved('a');
      expect(app.isSaved('a'), isFalse);
    });

    test('a paper ticked once counts for every scheme that wants it', () {
      final app = stateWith([schemeJson(id: 'a'), schemeJson(id: 'b')]);
      app.schemes = [
        Scheme.fromJson({
          ...schemeJson(id: 'a'),
          'documentsRequired': ['aadhaar', 'bankAccount'],
        }),
        Scheme.fromJson({
          ...schemeJson(id: 'b'),
          'documentsRequired': ['aadhaar'],
        }),
      ];

      expect(app.documentsHeldFor(app.schemes[0]), 0);
      app.toggleDocument('aadhaar');
      expect(app.documentsHeldFor(app.schemes[0]), 1);
      expect(app.documentsHeldFor(app.schemes[1]), 1,
          reason: 'the tick must carry across schemes');
    });
  });

  group('persistence', () {
    test('answers, language and theme survive a restart', () async {
      final first = AppState();
      await first.load();
      first.setLang('en');
      first.answer('ageBand', '65plus');
      first.answer('situations', <String>['widow']);
      first.toggleSaved('ladki_bahin');
      first.toggleDocument('aadhaar');
      first.markIntroSeen();
      // The UI never waits on the disk, so the writes are fire-and-forget;
      // Store queues them, and `saved` is the last one in that queue.
      await first.saved;

      final blob = await Store().read();
      expect(blob['lang'], 'en');
      expect(blob['hasSeenIntro'], isTrue);
      final stored = (blob['profiles'] as List).single as Map<String, dynamic>;
      expect(stored['answers']['ageBand'], '65plus');
      expect(stored['answers']['situations'], ['widow']);
      expect(stored['saved'], ['ladki_bahin']);
      expect(stored['documents'], ['aadhaar']);
    });

    test('each person in the household keeps their own answers', () async {
      final app = AppState();
      await app.load();
      app.answer('ageBand', '65plus');
      final motherId = app.activeProfileId;

      app.addProfile('Beta');
      expect(app.profile['ageBand'], isNull,
          reason: 'a new person starts with a blank slate');
      app.answer('ageBand', '18to20');

      app.switchProfile(motherId);
      expect(app.profile['ageBand'], '65plus');
    });

    test('the last profile cannot be deleted out from under the app', () async {
      final app = AppState();
      await app.load();
      expect(app.canDeleteProfile, isFalse);
      app.deleteProfile(app.activeProfileId);
      expect(app.profiles, hasLength(1));
    });

    test('clearing wipes every profile and the stored blob', () async {
      final app = AppState();
      await app.load();
      app.answer('socialCategory', 'scst');
      app.toggleSaved('ladki_bahin');
      app.addProfile('Aai');
      // Deliberately not awaited: an erase must win against a save that is
      // still in flight, or "delete my data" would put it back.
      await app.clearAllData();

      expect(app.profiles, hasLength(1));
      expect(app.profile, isEmpty);
      expect(app.active.saved, isEmpty);
      expect(app.eligible, isEmpty);
      expect(app.hasSeenIntro, isFalse);
      expect(await Store().read(), isEmpty);
    });
  });
}
