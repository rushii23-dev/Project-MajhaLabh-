// Data models for MajhaLabh, parsed from content/questions.json and the
// category files under content/schemes/. Keep these in sync with the JSON
// shape and with content/README.md.

class Option {
  final String value;
  final Map<String, String> label; // {en, mr}
  Option(this.value, this.label);

  factory Option.fromJson(Map<String, dynamic> j) => Option(
        j['value'] as String,
        {'en': j['en'] as String, 'mr': j['mr'] as String},
      );
}

/// Where a question is asked.
///
/// Both kinds are ordinary questions to the eligibility engine — this only
/// decides which screen collects the answer, so moving one is a content edit.
enum QuestionStep {
  /// The "Your details" form: everything a person can answer without
  /// thinking, gathered on one screen before the real questions start.
  details,

  /// One at a time, with a progress bar. The default.
  onboarding;

  static QuestionStep parse(String? raw) =>
      raw == 'details' ? QuestionStep.details : QuestionStep.onboarding;
}

class Question {
  final String id;
  final String field;
  final String type; // 'single' | 'multi'
  final QuestionStep step;
  final Map<String, String> text; // {en, mr}
  final List<Option> options;

  Question(this.id, this.field, this.type, this.text, this.options,
      {this.step = QuestionStep.onboarding});

  bool get isMulti => type == 'multi';

  /// Too many options to page through one screenful at a time — the details
  /// form gives these a searchable picker instead of a list of tiles.
  bool get isLongList => options.length > 8;

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        j['id'] as String,
        j['field'] as String,
        j['type'] as String,
        {'en': j['en'] as String, 'mr': j['mr'] as String},
        (j['options'] as List)
            .map((o) => Option.fromJson(o as Map<String, dynamic>))
            .toList(),
        step: QuestionStep.parse(j['step'] as String?),
      );
}

/// Whether a scheme is fit to show anyone.
///
/// Only [active] reaches the user, and the filter lives in `AppState.load()`
/// so no screen can forget it. Anything we can't place — an unknown string in
/// the JSON, a typo — parses as [unverified], because the safe failure is a
/// scheme nobody sees, not a scheme somebody walks to an office for.
enum SchemeStatus {
  active,
  closed,
  unverified;

  static SchemeStatus parse(String? raw) => switch (raw) {
        'active' => SchemeStatus.active,
        'closed' => SchemeStatus.closed,
        _ => SchemeStatus.unverified,
      };
}

/// How much the app should trust its own copy of a scheme today.
///
/// A verified date that never ages is worse than no date at all: a green tick
/// earned two years ago reads as reassurance while the amount behind it has
/// quietly been revised. So confidence decays on its own, and the app admits
/// what it doesn't know without waiting for anyone to remember to re-check.
enum Freshness {
  /// Checked recently enough to state plainly.
  fresh,

  /// Old enough that the user should confirm the figure before acting on it.
  ageing,

  /// Never checked, or so old that we say so as loudly as if we never had.
  stale,
}

/// Online, at a counter, or either. Drives what the detail screen tells someone
/// who has no smartphone data and needs to know which office to walk to.
enum ApplicationMode {
  online,
  offline,
  both;

  static ApplicationMode parse(String? raw) => switch (raw) {
        'online' => ApplicationMode.online,
        'offline' => ApplicationMode.offline,
        _ => ApplicationMode.both,
      };
}

/// A paper a scheme asks for, from content/documents.json.
///
/// Schemes reference these by key rather than spelling the name out, so a user
/// who ticks "I have my income certificate" once has it counted for every
/// scheme that needs it — which is the whole point of the checklist.
class DocumentDef {
  final String id;
  final Map<String, String> label; // {en, mr}

  /// Written for someone who has never filled a government form: what the paper
  /// is and where to get it. Shown inline, because "domicile certificate" means
  /// nothing to most of the people this app is for.
  final Map<String, String> help;

  DocumentDef(this.id, this.label, this.help);

  factory DocumentDef.fromJson(String id, Map<String, dynamic> j) => DocumentDef(
        id,
        {'en': (j['en'] ?? '') as String, 'mr': (j['mr'] ?? '') as String},
        {
          'en': (j['help']?['en'] ?? '') as String,
          'mr': (j['help']?['mr'] ?? '') as String,
        },
      );
}

/// Where the user says they have got to with a scheme. Set by hand — the app
/// has no way to read a government system, and pretending otherwise would be a
/// lie the user acts on.
enum ApplicationStatus {
  none,
  interested,
  applied,
  received,
  rejected;

  static ApplicationStatus parse(String? raw) =>
      ApplicationStatus.values.firstWhere((s) => s.name == raw,
          orElse: () => ApplicationStatus.none);
}

/// One person being checked. A single phone in a household often serves the
/// whole family — "check for my mother", "check for my son" — so answers,
/// shortlist, statuses and owned papers all belong to a profile, not the app.
class Profile {
  final String id;
  String name;
  final Map<String, dynamic> answers = {}; // field -> String | List<String>
  final Set<String> saved = {};
  final Map<String, ApplicationStatus> statuses = {};

  /// Document keys this person already holds, carried across every scheme.
  final Set<String> documents = {};

  Profile({required this.id, required this.name});

  factory Profile.fromJson(Map<String, dynamic> j) {
    final p = Profile(
      id: j['id'] as String,
      name: (j['name'] as String?) ?? '',
    );
    (j['answers'] as Map?)?.forEach((k, v) {
      p.answers[k as String] = v is List ? v.cast<String>() : v;
    });
    p.saved.addAll(((j['saved'] as List?) ?? const []).cast<String>());
    p.documents.addAll(((j['documents'] as List?) ?? const []).cast<String>());
    (j['statuses'] as Map?)?.forEach((k, v) {
      p.statuses[k as String] = ApplicationStatus.parse(v as String?);
    });
    return p;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'answers': answers,
        'saved': saved.toList(),
        'documents': documents.toList(),
        'statuses': {
          for (final e in statuses.entries)
            if (e.value != ApplicationStatus.none) e.key: e.value.name
        },
      };
}

class Scheme {
  final String id;
  final String category;
  final String chipColor; // coral | sage | blue
  final String benefitType; // recurring | oneTime | cover

  final Map<String, String> short;
  final Map<String, String> name;
  final Map<String, String> summary;
  final Map<String, String> benefit;

  // ---- the receipt: how we know this scheme is real and current ----
  final SchemeStatus status;

  /// The day a human last checked this scheme against [officialUrl]. Null means
  /// nobody has yet — the detail screen says so out loud rather than implying a
  /// check that never happened.
  final DateTime? lastVerified;

  /// Where the numbers came from, in the user's language.
  final Map<String, String> sourceNote;
  final String officialUrl;
  final Map<String, String> department;
  final String? helpline;

  // ---- what it's worth ----
  final int annualValue; // 0 unless recurring
  final bool valueIsEstimate;
  final int oneTimeValue; // 0 unless oneTime
  final int coverValue; // 0 unless cover

  // ---- how to get it ----
  final ApplicationMode applicationMode;

  /// Null means the scheme is open-ended, which is most of them. A date means
  /// the window shuts — and that is worth shouting about.
  final DateTime? applicationDeadline;
  /// Keys into content/documents.json, not free text — see [DocumentDef].
  final List<String> documentsRequired;
  final Map<String, List<String>> applySteps; // {en:[...], mr:[...]}

  final List<String> tags;
  final Map<String, List<String>> eligibility; // field -> allowed values

  Scheme({
    required this.id,
    required this.category,
    required this.chipColor,
    required this.benefitType,
    required this.short,
    required this.name,
    required this.summary,
    required this.benefit,
    required this.status,
    required this.lastVerified,
    required this.sourceNote,
    required this.officialUrl,
    required this.department,
    required this.helpline,
    required this.annualValue,
    required this.valueIsEstimate,
    required this.oneTimeValue,
    required this.coverValue,
    required this.applicationMode,
    required this.applicationDeadline,
    required this.documentsRequired,
    required this.applySteps,
    required this.tags,
    required this.eligibility,
  });

  bool get isRecurring => benefitType == 'recurring';

  /// True when nobody has ever checked this scheme against [officialUrl].
  /// The UI owes the user that admission.
  bool get isUnverifiedDate => lastVerified == null;

  // ---- ageing ----
  //
  // Everything below takes `today` rather than reading the clock itself. One
  // frame can then never disagree with itself about what day it is, and a test
  // can stand still — which matters, because these are the rules that decide
  // whether someone is told to walk to an office.

  /// Windows for [freshnessOn], in days.
  ///
  /// Six months is the ordinary re-check cycle. A year is the outer limit
  /// because both budgets — central in February, Maharashtra in March — fall
  /// inside one, so anything older has almost certainly seen a revision we
  /// have not read.
  static const freshDays = 183;
  static const staleDays = 365;

  Freshness freshnessOn(DateTime today) {
    final checked = lastVerified;
    if (checked == null) return Freshness.stale;
    final age = _day(today).difference(_day(checked)).inDays;
    // A date in the future is a content bug, not a fresher check.
    if (age < 0) return Freshness.stale;
    if (age <= freshDays) return Freshness.fresh;
    if (age <= staleDays) return Freshness.ageing;
    return Freshness.stale;
  }

  /// Days left to apply. Null when the scheme is open-ended, negative once the
  /// window has shut.
  int? daysLeftOn(DateTime today) {
    final close = applicationDeadline;
    return close == null ? null : _day(close).difference(_day(today)).inDays;
  }

  /// True once the application window has shut.
  ///
  /// Inclusive and date-only: a deadline of the 9th means the 9th is still a
  /// day you can apply, in every timezone the phone might be set to.
  bool isExpiredOn(DateTime today) => (daysLeftOn(today) ?? 1) < 0;

  /// Open, but not for much longer. A real government cut-off is worth saying
  /// out loud — this is the deadline the department published, not urgency we
  /// invented to make someone hurry.
  bool isClosingSoonOn(DateTime today) {
    final left = daysLeftOn(today);
    return left != null && left >= 0 && left <= 30;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static Map<String, String> _bi(dynamic v) => v is Map
      ? {'en': (v['en'] ?? '') as String, 'mr': (v['mr'] ?? '') as String}
      : const {'en': '', 'mr': ''};

  static Map<String, List<String>> _biList(dynamic v) {
    List<String> side(String k) =>
        v is Map && v[k] is List ? (v[k] as List).cast<String>() : const [];
    return {'en': side('en'), 'mr': side('mr')};
  }

  /// Lenient on purpose. `test/content_validator_test.dart` is what rejects bad
  /// content, and it runs on every build — so this parser's job is to avoid
  /// taking the app down at 6am on a phone we can't reach, not to police data.
  static DateTime? _date(dynamic v) =>
      v is String ? DateTime.tryParse(v) : null;

  factory Scheme.fromJson(Map<String, dynamic> j) {
    final elig = <String, List<String>>{};
    (j['eligibility'] as Map<String, dynamic>).forEach((k, v) {
      elig[k] = (v as List).cast<String>();
    });
    return Scheme(
      id: j['id'] as String,
      category: j['category'] as String,
      chipColor: j['chipColor'] as String,
      benefitType: j['benefitType'] as String,
      short: _bi(j['short']),
      name: _bi(j['name']),
      summary: _bi(j['summary']),
      benefit: _bi(j['benefit']),
      status: SchemeStatus.parse(j['status'] as String?),
      lastVerified: _date(j['lastVerified']),
      sourceNote: _bi(j['sourceNote']),
      officialUrl: j['officialUrl'] as String,
      department: _bi(j['department']),
      helpline: j['helpline'] as String?,
      annualValue: (j['annualValueINR'] as int?) ?? 0,
      valueIsEstimate: (j['annualValueIsEstimate'] as bool?) ?? false,
      oneTimeValue: (j['oneTimeValueINR'] as int?) ?? 0,
      coverValue: (j['coverValueINR'] as int?) ?? 0,
      applicationMode: ApplicationMode.parse(j['applicationMode'] as String?),
      applicationDeadline: _date(j['applicationDeadline']),
      documentsRequired:
          (j['documentsRequired'] as List?)?.cast<String>() ?? const [],
      applySteps: _biList(j['applySteps']),
      tags: (j['tags'] as List?)?.cast<String>() ?? const [],
      eligibility: elig,
    );
  }
}
