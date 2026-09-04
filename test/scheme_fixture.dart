// Shared scheme fixture.
//
// Lives outside any one test file because several suites need to build a
// scheme by hand, and a schema addition should mean one edit here rather than
// a broken test in every file that ever mentioned a scheme.

/// A scheme with only the fields a test cares about. Everything else gets a
/// harmless default so a schema addition doesn't break every test here.
Map<String, dynamic> schemeJson({
  required String id,
  String status = 'active',
  String benefitType = 'recurring',
  int? annualValueINR = 12000,
  int? oneTimeValueINR,
  int? coverValueINR,
  Map<String, dynamic> eligibility = const {},
  String? lastVerified,
  String? applicationDeadline,
}) =>
    {
      'id': id,
      'category': 'women',
      'chipColor': 'coral',
      'status': status,
      'lastVerified': lastVerified,
      'short': {'en': id, 'mr': id},
      'name': {'en': id, 'mr': id},
      'summary': {'en': '', 'mr': ''},
      'benefitType': benefitType,
      'benefit': {'en': '', 'mr': ''},
      if (annualValueINR != null) 'annualValueINR': annualValueINR,
      if (oneTimeValueINR != null) 'oneTimeValueINR': oneTimeValueINR,
      if (coverValueINR != null) 'coverValueINR': coverValueINR,
      'applicationDeadline': applicationDeadline,
      'applicationMode': 'both',
      'documentsRequired': <String>[],
      'applySteps': {'en': <String>[], 'mr': <String>[]},
      'eligibility': eligibility,
      'department': {'en': '', 'mr': ''},
      'helpline': null,
      'officialUrl': 'https://example.gov.in',
      'sourceNote': {'en': '', 'mr': ''},
      'tags': <String>[],
    };
