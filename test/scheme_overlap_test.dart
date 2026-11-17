// Guards the one mistake that corrupts the headline figure: showing the same
// money twice.
//
// Several entries deliberately MERGE a central scheme with the Maharashtra
// scheme that actually pays it -- "PM-Kisan & Namo Shetkari", "Indira Gandhi /
// State Disability Pension", Shravanbal, Sanjay Gandhi Niradhar. A later batch
// of content added the central halves again as separate entries, and for a
// farmer that quietly doubled ₹6,000 into ₹12,000 on the reveal screen.
//
// The reveal figure is the one number this whole app exists to get right. If a
// merged entry is ever split for real, delete its pairing below in the same
// commit -- do not just make the test pass.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/app_state.dart';
import 'package:majhalabh/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A merged entry, and the scheme ids that must NOT also exist on their own.
const _merged = <String, List<String>>{
  'pm_kisan_namo': ['pm_kisan', 'namo_shetkari'],
  'divyang_pension': ['ignpds', 'sgpds'],
  'shravanbal_pension': ['ignoaps'],
  'sanjay_gandhi_niradhar': ['ignwps'],
  'ramai_awas': ['shabari_gharkul'],
  'ayushman_mjpjay': ['pmjay', 'mjpjay'],
};

List<Map<String, dynamic>> _loadSchemes() {
  final dir = Directory('content/schemes');
  final out = <Map<String, dynamic>>[];
  for (final f in dir.listSync().whereType<File>()) {
    if (!f.path.endsWith('.json')) continue;
    final doc = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final s in doc['schemes'] as List) {
      out.add(s as Map<String, dynamic>);
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final schemes = _loadSchemes();
  final ids = schemes.map((s) => s['id'] as String).toSet();

  test('no merged entry sits alongside the scheme it already contains', () {
    final clashes = <String>[];
    _merged.forEach((merged, parts) {
      if (!ids.contains(merged)) return;
      for (final part in parts) {
        if (ids.contains(part)) {
          clashes.add('"$part" exists as its own scheme, but "$merged" '
              'already includes it — the amount would be counted twice');
        }
      }
    });
    expect(clashes, isEmpty, reason: clashes.join('\n'));
  });

  test('only recurring schemes carry a yearly amount', () {
    // oneTime grants and insurance cover are real benefits but they are not
    // yearly income, and the validator already rejects annualValueINR on them.
    // This checks the other direction: nothing recurring is silently worth 0.
    final zero = schemes
        .where((s) => s['status'] == 'active')
        .where((s) => s['benefitType'] == 'recurring')
        .where((s) => (s['annualValueINR'] as int? ?? 0) <= 0)
        .map((s) => s['id'])
        .toList();
    expect(zero, isEmpty,
        reason: 'recurring schemes worth nothing: $zero');
  });

  test('a farmer is not paid PM-Kisan twice', () async {
    // The concrete case that went wrong. A landholding farmer must see the
    // combined PM-Kisan + Namo Shetkari entry once and nothing that repeats it.
    final app = AppState()
      ..schemes = schemes
          .where((s) => s['status'] == 'active')
          .map(Scheme.fromJson)
          .toList();
    app.profile
      ..['district'] = 'pune'
      ..['areaType'] = 'rural'
      ..['ageBand'] = '41to64'
      ..['gender'] = 'male'
      ..['incomeBand'] = 'below21k'
      ..['socialCategory'] = 'open'
      ..['occupation'] = 'farmer'
      ..['ownsFarmLand'] = 'yes'
      ..['situations'] = <String>['none'];
    app.computeEligible();

    final matched = app.eligible.map((s) => s.id).toList();
    expect(matched, contains('pm_kisan_namo'));
    expect(matched, isNot(contains('namo_shetkari')));

    // And every eligible scheme appears once.
    expect(matched.toSet().length, matched.length,
        reason: 'a scheme matched twice: $matched');
  });
}
