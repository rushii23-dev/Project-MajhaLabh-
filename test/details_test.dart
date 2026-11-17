// Covers the "Your details" form: that it is a front door rather than a gate,
// that the facts it collects reach the eligibility engine like any other
// answer, and that the promise it makes about privacy is actually kept.

import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scheme_fixture.dart';

Map<String, dynamic> questionJson({
  required String id,
  required String field,
  String type = 'single',
  String? step,
  List<String> values = const ['a', 'b'],
}) =>
    {
      'id': id,
      'field': field,
      'type': type,
      if (step != null) 'step': step,
      'en': id,
      'mr': id,
      'options': [
        for (final v in values) {'value': v, 'en': v, 'mr': v}
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  AppState stateWith(List<Map<String, dynamic>> questions) =>
      AppState()..questions = questions.map(Question.fromJson).toList();

  group('the two steps', () {
    test('a question without a step is asked in the question flow', () {
      final app = stateWith([questionJson(id: 'age', field: 'ageBand')]);
      expect(app.questions.single.step, QuestionStep.onboarding);
      expect(app.onboardingQuestions.map((q) => q.id), ['age']);
      expect(app.detailQuestions, isEmpty);
    });

    test('moving a question to the details form is a content edit', () {
      final app = stateWith([
        questionJson(id: 'district', field: 'district', step: 'details'),
        questionJson(id: 'age', field: 'ageBand'),
      ]);
      expect(app.detailQuestions.map((q) => q.id), ['district']);
      expect(app.onboardingQuestions.map((q) => q.id), ['age']);
    });

    test('an unrecognised step falls back to the question flow', () {
      final app =
          stateWith([questionJson(id: 'x', field: 'x', step: 'somewhere')]);
      expect(app.questions.single.step, QuestionStep.onboarding,
          reason: 'a typo must not silently drop a question off both screens');
    });
  });

  group('completeness', () {
    test('details are done when every details question is answered', () {
      final app = stateWith([
        questionJson(id: 'district', field: 'district', step: 'details'),
        questionJson(id: 'age', field: 'ageBand'),
      ]);
      expect(app.detailsComplete, isFalse);

      app.profile['district'] = 'a';
      expect(app.detailsComplete, isTrue,
          reason: 'the unanswered onboarding question must not hold the '
              'details form shut');
      expect(app.onboardingComplete, isFalse);

      app.profile['ageBand'] = 'a';
      expect(app.onboardingComplete, isTrue);
    });

    test('a blank name never blocks anyone', () {
      final app = stateWith(
          [questionJson(id: 'district', field: 'district', step: 'details')]);
      app.profile['district'] = 'a';

      expect(app.active.name, isEmpty);
      expect(app.detailsComplete, isTrue,
          reason: 'a name is a courtesy — nobody is stopped at the door for '
              'declining to type one');
      // The fallback name follows the language rather than being frozen at
      // install time. English is the default; switching must carry it over.
      expect(app.profileName(app.active), 'My details');
      app.lang = 'mr';
      expect(app.profileName(app.active), 'माझी माहिती');
    });

    test('an app with no details questions skips the form entirely', () {
      final app = stateWith([questionJson(id: 'age', field: 'ageBand')]);
      expect(app.detailsComplete, isTrue,
          reason: 'removing the last details question from the JSON must not '
              'leave users stuck on an empty form');
    });
  });

  group('details answers are ordinary answers', () {
    test('a scheme can filter on district exactly like any other field', () {
      final app = stateWith([
        questionJson(
            id: 'district',
            field: 'district',
            step: 'details',
            values: ['pune', 'nashik']),
      ]);
      app.schemes = [
        Scheme.fromJson(schemeJson(id: 'puneOnly', eligibility: {
          'district': ['pune']
        })),
      ];

      app.profile['district'] = 'nashik';
      app.computeEligible();
      expect(app.eligible, isEmpty);

      app.profile['district'] = 'pune';
      app.computeEligible();
      expect(app.eligible.map((s) => s.id), ['puneOnly'],
          reason: 'the details form feeds the same engine — no special case');
    });

    test('the criteria list explains a district rule in the same words', () {
      final app = stateWith([
        questionJson(
            id: 'district',
            field: 'district',
            step: 'details',
            values: ['pune', 'nashik']),
      ]);
      final scheme = Scheme.fromJson(schemeJson(id: 'x', eligibility: {
        'district': ['pune']
      }));
      app.profile['district'] = 'nashik';

      final unmet = app.unmetFor(scheme);
      expect(unmet, hasLength(1));
      expect(unmet.single.field, 'district');
      expect(unmet.single.userLabel, 'nashik');
    });
  });

  group('rendering hints', () {
    test('a long option list asks for a picker instead of a row of tiles', () {
      final short = Question.fromJson(
          questionJson(id: 's', field: 's', values: ['a', 'b']));
      final long = Question.fromJson(questionJson(
          id: 'l',
          field: 'l',
          values: List.generate(36, (i) => 'd$i')));

      expect(short.isLongList, isFalse);
      expect(long.isLongList, isTrue);
    });
  });

  group('the real content', () {
    test('district and area are asked on the details form, and nothing else',
        () async {
      final app = AppState();
      await app.load();

      expect(app.detailQuestions.map((q) => q.field), ['district', 'areaType'],
          reason: 'the details form is for facts a person knows without '
              'thinking — keep it short');
      expect(app.onboardingQuestions, hasLength(7),
          reason: 'the question flow itself must not have grown');
    });

    test('every Maharashtra district is offered', () async {
      final app = AppState();
      await app.load();
      final district =
          app.detailQuestions.firstWhere((q) => q.field == 'district');

      expect(district.options, hasLength(36),
          reason: 'Maharashtra has 36 districts — a missing one is a person '
              'who cannot finish the form');
      final values = district.options.map((o) => o.value).toSet();
      expect(values, hasLength(36), reason: 'duplicate district values');
      // The renamed ones, because the old names are what people still say.
      for (final each in ['pune', 'chhatrapatiSambhajinagar', 'dharashiv',
        'ahilyanagar', 'mumbaiCity', 'mumbaiSuburban']) {
        expect(values, contains(each));
      }
    });
  });
}
