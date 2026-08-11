// Proves the content actually loads the way it will on a phone: category files
// discovered through the asset manifest, closed and unverified schemes filtered
// out before any screen sees them.
//
// This is the test that fails if someone adds content/schemes/foo.json and
// forgets that it needs no pubspec entry — or removes the directory entry and
// silently ships an app with no schemes at all.

import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('finds every category file without a hardcoded list', () async {
    final app = AppState();
    await app.load();

    expect(app.loaded, isTrue);
    expect(app.questions, isNotEmpty);
    expect(app.schemes.length, greaterThanOrEqualTo(10),
        reason: 'the asset manifest lookup found fewer schemes than exist — '
            'is content/schemes/ still listed in pubspec.yaml?');

    // Files are merged, not overwritten: essentials.json holds two.
    final categories = app.schemes.map((s) => s.category).toSet();
    expect(categories, contains('women'));
    expect(categories, contains('farmers'));
    expect(categories, contains('essentials'));
  });

  test('only active schemes get past load()', () async {
    final app = AppState();
    await app.load();
    expect(app.schemes.every((s) => s.status == SchemeStatus.active), isTrue,
        reason: 'a closed or unverified scheme reached the app');
  });

  test('a real profile produces real matches', () async {
    final app = AppState();
    await app.load();

    // A 30-year-old woman in a low-income household.
    app.profile.addAll({
      'ageBand': '21to40',
      'gender': 'female',
      'incomeBand': 'below21k',
      'socialCategory': 'obc',
      'occupation': 'homemaker',
      'ownsFarmLand': 'no',
      'situations': <String>['none'],
    });
    app.computeEligible();

    expect(app.eligible, isNotEmpty);
    expect(app.eligible.map((s) => s.id), contains('ladki_bahin'));
    expect(app.yearlyTotal, greaterThan(0));

    // She owns no land and farms nothing, so the farmer scheme must not appear.
    expect(app.eligible.map((s) => s.id), isNot(contains('pm_kisan_namo')));
  });

  test('a returning user with a complete profile skips straight to results',
      () async {
    SharedPreferences.setMockInitialValues({});
    final first = AppState();
    await first.load();
    for (final q in first.questions) {
      first.answer(q.field, q.isMulti ? <String>['none'] : q.options.first.value);
    }
    await first.saved;

    final returning = AppState();
    await returning.load();
    expect(returning.onboardingComplete, isTrue);
    expect(returning.eligible, isNotEmpty,
        reason: 'load() should have recomputed eligibility from the saved '
            'answers, so a returning user is not asked everything again');
  });
}
