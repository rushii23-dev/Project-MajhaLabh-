// Guards content/, which is the part of MajhaLabh that can actually hurt
// someone. A wrong amount or a dead link sends a person to a government office
// for half a day to be turned away, so the cheap checks that catch those errors
// run on every build.
//
// These read the JSON from disk rather than through rootBundle: the point is to
// fail `flutter test` before anything is packaged into an APK.
//
// Every check collects all its problems and reports them together — fixing
// content one error per test run is miserable.

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

const _statuses = {'active', 'closed', 'unverified'};
const _chipColors = {'coral', 'sage', 'blue'};
const _benefitTypes = {'recurring', 'oneTime', 'cover'};
const _applicationModes = {'online', 'offline', 'both'};

/// Keys a scheme may carry. Anything else is a typo — and a typo in a key name
/// is invisible at runtime, because the parser just doesn't find the field.
const _knownKeys = {
  'id', 'category', 'chipColor', 'status', 'lastVerified',
  'short', 'name', 'summary', 'benefitType', 'benefit',
  'annualValueINR', 'annualValueIsEstimate', 'oneTimeValueINR', 'coverValueINR',
  'applicationDeadline', 'applicationMode', 'documentsRequired', 'applySteps',
  'eligibility', 'department', 'helpline', 'officialUrl', 'sourceNote', 'tags',
};

/// Keys that must be present even when their value is null, so that "no
/// deadline" and "nobody has verified this" are decisions someone made rather
/// than fields someone forgot.
const _requiredKeys = {
  'id', 'category', 'chipColor', 'status', 'lastVerified',
  'short', 'name', 'summary', 'benefitType', 'benefit',
  'applicationDeadline', 'applicationMode', 'documentsRequired', 'applySteps',
  'eligibility', 'department', 'helpline', 'officialUrl', 'sourceNote', 'tags',
};

const _bilingualText = {
  'short', 'name', 'summary', 'benefit', 'department', 'sourceNote'
};

/// `documentsRequired` is deliberately not here: it holds keys into
/// documents.json, not prose, so that ticking "I have my income certificate"
/// once counts for every scheme that asks for it.
const _bilingualLists = {'applySteps'};

final _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

Map<String, dynamic> _readJson(File f) =>
    jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

List<File> _schemeFiles() {
  final dir = Directory('content/schemes');
  if (!dir.existsSync()) {
    throw StateError('content/schemes/ is missing — the loader reads it.');
  }
  return dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

String _stem(File f) =>
    f.uri.pathSegments.last.replaceAll(RegExp(r'\.json$'), '');

void _report(List<String> problems) {
  if (problems.isNotEmpty) fail('\n${problems.join('\n')}\n');
}

void main() {
  // What questions.json says a profile field can hold. The eligibility rules
  // are checked against this, so a scheme can never wait for an answer the app
  // has no way to collect.
  late Map<String, Set<String>> allowedValues;
  late List<Map<String, dynamic>> schemes;
  late Map<String, String> schemeFile; // scheme id -> file it came from
  late Map<String, dynamic> documentDefs;

  setUpAll(() {
    documentDefs =
        _readJson(File('content/documents.json'))['documents'] as Map<String, dynamic>;
    final q = _readJson(File('content/questions.json'));
    allowedValues = {
      for (final raw in (q['questions'] as List))
        (raw as Map<String, dynamic>)['field'] as String: {
          for (final o in (raw['options'] as List))
            (o as Map<String, dynamic>)['value'] as String
        }
    };

    schemes = [];
    schemeFile = {};
    for (final f in _schemeFiles()) {
      for (final s in (_readJson(f)['schemes'] as List)) {
        final scheme = s as Map<String, dynamic>;
        schemes.add(scheme);
        schemeFile[scheme['id'] as String? ?? '?'] = _stem(f);
      }
    }
  });

  group('questions.json', () {
    test('is well formed and bilingual', () {
      final q = _readJson(File('content/questions.json'));
      final problems = <String>[];
      final seenIds = <String>{}, seenFields = <String>{};

      for (final raw in (q['questions'] as List)) {
        final question = raw as Map<String, dynamic>;
        final id = question['id'] as String?;
        final field = question['field'] as String?;
        final where = 'question "${id ?? '?'}"';

        if (id == null || id.isEmpty) problems.add('a question has no id');
        if (field == null || field.isEmpty) problems.add('$where has no field');
        if (id != null && !seenIds.add(id)) problems.add('duplicate id "$id"');
        if (field != null && !seenFields.add(field)) {
          problems.add('$where reuses field "$field" — answers would collide');
        }
        if (!{'single', 'multi'}.contains(question['type'])) {
          problems.add('$where has type "${question['type']}"');
        }
        for (final lang in ['en', 'mr']) {
          if ((question[lang] as String?)?.trim().isEmpty ?? true) {
            problems.add('$where has no $lang text');
          }
        }
        final options = question['options'] as List?;
        if (options == null || options.isEmpty) {
          problems.add('$where has no options');
          continue;
        }
        final seenValues = <String>{};
        for (final o in options) {
          final opt = o as Map<String, dynamic>;
          final value = opt['value'] as String?;
          if (value == null || value.isEmpty) {
            problems.add('$where has an option with no value');
          } else if (!seenValues.add(value)) {
            problems.add('$where has duplicate option "$value"');
          }
          for (final lang in ['en', 'mr']) {
            if ((opt[lang] as String?)?.trim().isEmpty ?? true) {
              problems.add('$where option "$value" has no $lang label');
            }
          }
        }
      }
      _report(problems);
    });
  });

  group('documents.json', () {
    test('every paper is named and explained in both languages', () {
      final problems = <String>[];
      documentDefs.forEach((id, raw) {
        if (raw is! Map) {
          problems.add('document "$id" is not an object');
          return;
        }
        for (final lang in ['en', 'mr']) {
          if ((raw[lang] as String?)?.trim().isEmpty ?? true) {
            problems.add('document "$id" has no $lang name');
          }
          // The help text is the thing that makes "domicile certificate" mean
          // something to the person who has to go and get one.
          if ((raw['help']?[lang] as String?)?.trim().isEmpty ?? true) {
            problems.add('document "$id" has no $lang explanation');
          }
        }
      });
      _report(problems);
    });
  });

  group('schemes', () {
    test('every file is named after the category it holds', () {
      final problems = <String>[];
      for (final f in _schemeFiles()) {
        final stem = _stem(f);
        for (final s in (_readJson(f)['schemes'] as List)) {
          final scheme = s as Map<String, dynamic>;
          if (scheme['category'] != stem) {
            problems.add('${scheme['id']} is in $stem.json but its category is '
                '"${scheme['category']}" — move it or fix the category');
          }
        }
      }
      _report(problems);
    });

    test('ids are unique across every file', () {
      final problems = <String>[];
      final seen = <String>{};
      for (final s in schemes) {
        final id = s['id'] as String?;
        if (id == null || id.isEmpty) {
          problems.add('a scheme has no id');
        } else if (!seen.add(id)) {
          problems.add('duplicate scheme id "$id"');
        }
      }
      _report(problems);
    });

    test('no field is missing, misspelled, or an unknown value', () {
      final problems = <String>[];
      for (final s in schemes) {
        final id = s['id'] ?? '?';

        for (final key in _requiredKeys) {
          if (!s.containsKey(key)) problems.add('$id is missing "$key"');
        }
        for (final key in s.keys) {
          if (!key.startsWith('_') && !_knownKeys.contains(key)) {
            problems.add('$id has unknown key "$key" — typo?');
          }
        }

        void oneOf(String key, Set<String> allowed) {
          if (s.containsKey(key) && !allowed.contains(s[key])) {
            problems.add('$id has $key "${s[key]}", expected one of $allowed');
          }
        }

        oneOf('status', _statuses);
        oneOf('chipColor', _chipColors);
        oneOf('benefitType', _benefitTypes);
        oneOf('applicationMode', _applicationModes);

        final helpline = s['helpline'];
        if (helpline != null &&
            (helpline is! String || helpline.trim().isEmpty)) {
          problems.add('$id has an empty helpline — use null, not ""');
        }
        final tags = s['tags'];
        if (tags is! List || tags.any((t) => t is! String || t.isEmpty)) {
          problems.add('$id has a malformed tags list');
        }
      }
      _report(problems);
    });

    test('every scheme carries a usable official link', () {
      final problems = <String>[];
      for (final s in schemes) {
        final url = s['officialUrl'];
        if (url is! String || url.isEmpty) {
          problems.add('${s['id']} has no officialUrl');
        } else if (!url.startsWith('https://')) {
          // The link is the app's whole claim to being trustworthy. Sending
          // someone's Aadhaar-adjacent browsing over plain http isn't it.
          problems.add('${s['id']} officialUrl is not https: $url');
        }
      }
      _report(problems);
    });

    test('dates are ISO, real, and not in the future', () {
      final problems = <String>[];
      final today = DateTime.now();
      for (final s in schemes) {
        for (final key in ['lastVerified', 'applicationDeadline']) {
          final raw = s[key];
          if (raw == null) continue;
          if (raw is! String || !_isoDate.hasMatch(raw)) {
            problems.add('${s['id']} $key "$raw" is not YYYY-MM-DD');
            continue;
          }
          final parsed = DateTime.tryParse(raw);
          if (parsed == null) {
            problems.add('${s['id']} $key "$raw" is not a real date');
          } else if (key == 'lastVerified' && parsed.isAfter(today)) {
            problems.add('${s['id']} claims it was verified on $raw, '
                'which has not happened yet');
          }
        }
      }
      _report(problems);
    });

    test('nothing user-facing is missing its Marathi', () {
      final problems = <String>[];
      for (final s in schemes) {
        final id = s['id'] ?? '?';

        for (final key in _bilingualText) {
          final v = s[key];
          if (v is! Map) {
            problems.add('$id $key is not an {en, mr} object');
            continue;
          }
          for (final lang in ['en', 'mr']) {
            if ((v[lang] as String?)?.trim().isEmpty ?? true) {
              problems.add('$id $key has no $lang text');
            }
          }
        }

        for (final key in _bilingualLists) {
          final v = s[key];
          if (v is! Map) {
            problems.add('$id $key is not an {en, mr} object');
            continue;
          }
          final en = v['en'], mr = v['mr'];
          if (en is! List || en.isEmpty) problems.add('$id $key has no en list');
          if (mr is! List || mr.isEmpty) problems.add('$id $key has no mr list');
          if (en is List && mr is List && en.length != mr.length) {
            // Parallel translations. Different lengths means a line was
            // dropped, and a dropped line is a missing document or step.
            problems.add('$id $key has ${en.length} en entries but '
                '${mr.length} mr — a line was lost in translation');
          }
        }
      }
      _report(problems);
    });

    test('every paper a scheme asks for exists in documents.json', () {
      final problems = <String>[];
      for (final s in schemes) {
        final docs = s['documentsRequired'];
        if (docs is! List) {
          problems.add('${s['id']} documentsRequired is not a list of keys');
          continue;
        }
        for (final d in docs) {
          if (d is! String || d.isEmpty) {
            problems.add('${s['id']} has a malformed document key');
          } else if (!documentDefs.containsKey(d)) {
            // Without this the detail screen silently drops the row, and the
            // user walks to the office missing a paper nobody told them about.
            problems.add('${s['id']} asks for "$d", which is not in '
                'documents.json — add it there or fix the key');
          }
        }
        if (docs.toSet().length != docs.length) {
          problems.add('${s['id']} lists the same document twice');
        }
      }
      _report(problems);
    });

    test('eligibility only asks about answers the app collects', () {
      final problems = <String>[];
      for (final s in schemes) {
        final elig = s['eligibility'];
        if (elig is! Map || elig.isEmpty) {
          problems.add('${s['id']} has no eligibility rules — it would match '
              'everyone, including people it cannot help');
          continue;
        }
        elig.forEach((field, allowed) {
          final known = allowedValues[field];
          if (known == null) {
            problems.add('${s['id']} filters on "$field", which no question in '
                'questions.json sets — this scheme can never match');
            return;
          }
          if (allowed is! List || allowed.isEmpty) {
            problems.add('${s['id']} eligibility.$field is empty');
            return;
          }
          for (final v in allowed) {
            if (!known.contains(v)) {
              problems.add('${s['id']} eligibility.$field allows "$v", which is '
                  'not an option on that question — this rule never fires');
            }
          }
        });
      }
      _report(problems);
    });

    test('a benefit type that promises money carries the amount', () {
      final problems = <String>[];
      for (final s in schemes) {
        final id = s['id'] ?? '?';
        switch (s['benefitType']) {
          case 'recurring':
            final v = s['annualValueINR'];
            if (v is! int || v <= 0) {
              problems.add('$id is recurring but annualValueINR is "$v" — it '
                  'would add nothing to the reveal total');
            }
          case 'oneTime':
            final v = s['oneTimeValueINR'];
            if (v is! int || v <= 0) {
              problems.add('$id is oneTime but oneTimeValueINR is "$v"');
            }
            if (s.containsKey('annualValueINR')) {
              problems.add('$id is oneTime but carries annualValueINR — that '
                  'would be summed into the yearly headline figure');
            }
          case 'cover':
            if (s.containsKey('annualValueINR')) {
              problems.add('$id is cover but carries annualValueINR — cover is '
                  'not cash and must not be summed into the yearly total');
            }
        }
        if (s['annualValueIsEstimate'] != null &&
            s['annualValueIsEstimate'] is! bool) {
          problems.add('$id annualValueIsEstimate must be true or false');
        }
      }
      _report(problems);
    });

    test('at least one scheme survives the active filter', () {
      // If this ever fails, the app opens on an empty list and every user is
      // told there is nothing for them.
      final active = schemes.where((s) => s['status'] == 'active').length;
      expect(active, greaterThan(0),
          reason: 'no scheme has status "active" — the app would show nothing');
    });
  });

  test('the maintenance backlog is reported, not hidden', () {
    // Deliberately not a failure. Schemes ship with lastVerified: null, the app
    // says so out loud, and a deadline can pass between two releases without
    // anyone doing anything wrong — that is exactly why the app ages its own
    // content at runtime. This exists so the backlog stays visible on every
    // test run instead of quietly becoming permanent.
    //
    // Thresholds are Scheme.freshDays / Scheme.staleDays, kept in step by hand:
    // importing the app's models here would defeat the point of a check that
    // reads the files from disk.
    const freshDays = 183, staleDays = 365;
    final today = DateTime.now();
    final active = schemes.where((s) => s['status'] == 'active').toList();

    final never = <String>[], ageing = <String>[], stale = <String>[];
    final closed = <String>[];

    for (final s in active) {
      final id = '${s['id']}';
      final checked = DateTime.tryParse('${s['lastVerified']}');
      if (checked == null) {
        never.add(id);
      } else {
        final age = today.difference(checked).inDays;
        if (age > staleDays) {
          stale.add('$id (${age}d)');
        } else if (age > freshDays) {
          ageing.add('$id (${age}d)');
        }
      }

      final deadline = DateTime.tryParse('${s['applicationDeadline']}');
      if (deadline != null && today.difference(deadline).inDays > 0) {
        closed.add('$id (closed ${s['applicationDeadline']})');
      }
    }

    void report(String heading, List<String> ids) {
      if (ids.isEmpty) return;
      // ignore: avoid_print
      print('\n${ids.length} of ${active.length} active schemes $heading:\n'
          '  ${ids.join(', ')}');
    }

    report('have never been verified against their official source', never);
    report('were verified over six months ago and now read as "confirm this"',
        ageing);
    report('were verified over a year ago and now read as out of date', stale);
    report('have an application window that has already shut — the app hides '
        'them from eligibility, but the entry is worth revisiting', closed);

    if (never.isNotEmpty || ageing.isNotEmpty || stale.isNotEmpty ||
        closed.isNotEmpty) {
      // ignore: avoid_print
      print('\nTrack these in content/COVERAGE.md.\n');
    }
    expect(active, isNotEmpty);
  });
}
