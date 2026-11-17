import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, AssetManifest;
import 'auth.dart';
import 'models.dart';
import 'store.dart';

/// One eligibility rule, resolved against a particular person's answers.
///
/// The detail screen ticks and crosses these, and a near-miss is explained with
/// them ("your income is above the limit"). Criteria change by notification, so
/// saying *why* someone missed is both honest and useful — they may be able to
/// fix it, or we may be out of date.
class Criterion {
  final String field;
  final Map<String, String> question; // {en, mr}
  final List<String> allowedLabels;
  final String? userLabel; // null when the question was never answered
  final bool met;
  const Criterion({
    required this.field,
    required this.question,
    required this.allowedLabels,
    required this.userLabel,
    required this.met,
  });
}

/// Single source of truth: language, theme, the household's profiles, and the
/// eligible schemes for whichever profile is being viewed.
class AppState extends ChangeNotifier {
  AppState({Store? store}) : _store = store ?? Store() {
    // There is always someone to be about. Seeding here rather than in load()
    // means every getter is safe from construction, with no null checks
    // scattered through the UI.
    _seedFirstProfile();
  }
  final Store _store;

  /// The app opens in English and offers Marathi in Settings and on the
  /// profile screen. Marathi is still a first-class language — every string
  /// exists in both and the validator fails the build on a missing one — but
  /// the first screen no longer asks a question before it has said anything.
  String lang = 'en';
  bool hasSeenIntro = false;

  /// A phone in a household often serves the whole family, so there is always
  /// at least one profile and the app works on whichever is active.
  final List<Profile> profiles = [];
  String activeProfileId = '';

  List<Question> questions = [];
  Map<String, DocumentDef> documents = {};

  /// Only schemes that survived the [SchemeStatus.active] filter.
  List<Scheme> schemes = [];
  List<Scheme> eligible = [];

  bool loaded = false;

  // ---- the clock ----

  /// Frozen "today" for tests. Nothing in the app should set this: content
  /// ages against the real calendar, and a test that ages with it would pass
  /// today and fail in six months.
  @visibleForTesting
  DateTime? clockOverride;

  /// Today, as a date. Every rule that depends on the calendar — deadlines,
  /// verification age — reads it here, so one screen can never think a window
  /// is open while another thinks it shut.
  DateTime get today {
    final now = clockOverride ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// The application window has shut. Such a scheme still exists — it stays
  /// browsable and stays in the shortlist, labelled closed — but it is never
  /// offered as something to claim and its money is never counted.
  bool isExpired(Scheme s) => s.isExpiredOn(today);

  bool isClosingSoon(Scheme s) => s.isClosingSoonOn(today);

  Freshness freshnessOf(Scheme s) => s.freshnessOn(today);

  /// True when the totals this app is showing rest on figures nobody has
  /// confirmed. The reveal screen says so rather than presenting a precise
  /// rupee figure it cannot stand behind.
  bool get eligibleTotalIsUnverified =>
      eligible.any((s) => s.isRecurring && freshnessOf(s) != Freshness.fresh);

  // ---- profiles ----

  Profile get active => profiles.firstWhere((p) => p.id == activeProfileId,
      orElse: () => profiles.first);

  /// The active person's answers. Screens read this as they always did; it just
  /// belongs to a profile now.
  Map<String, dynamic> get profile => active.answers;

  String _newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  void _seedFirstProfile() {
    profiles
      ..clear()
      ..add(Profile(id: _newId(), name: ''));
    activeProfileId = profiles.first.id;
  }

  /// An unnamed profile is the one the app created for you, so its name follows
  /// the language instead of being frozen at whatever was selected on install.
  String profileName(Profile p) =>
      p.name.isEmpty ? t('My details', 'माझी माहिती') : p.name;

  void addProfile(String name) {
    final p = Profile(id: _newId(), name: name.trim());
    profiles.add(p);
    activeProfileId = p.id;
    eligible = [];
    _persist();
    notifyListeners();
  }

  void switchProfile(String id) {
    if (!profiles.any((p) => p.id == id)) return;
    activeProfileId = id;
    computeEligible();
    _persist();
  }

  void renameProfile(String id, String name) {
    if (name.trim().isEmpty) return;
    profiles.firstWhere((p) => p.id == id).name = name.trim();
    _persist();
    notifyListeners();
  }

  /// The last profile is never removed — the app has to have someone to be
  /// about. Deleting it clears its answers instead.
  bool get canDeleteProfile => profiles.length > 1;

  void deleteProfile(String id) {
    if (!canDeleteProfile) return;
    profiles.removeWhere((p) => p.id == id);
    if (activeProfileId == id) activeProfileId = profiles.first.id;
    computeEligible();
    _persist();
  }

  // ---- loading ----

  /// Reads the saved state and the bundled content. Idempotent: the content is
  /// immutable once parsed, and at 200+ schemes re-parsing every category file
  /// is real work to redo for nothing.
  Future<void> load() async {
    if (loaded) return;
    _restore(await _store.read());

    final qRaw = await rootBundle.loadString('content/questions.json');
    questions = ((jsonDecode(qRaw)['questions']) as List)
        .map((e) => Question.fromJson(e as Map<String, dynamic>))
        .toList();

    final dRaw = await rootBundle.loadString('content/documents.json');
    documents = {
      for (final e in (jsonDecode(dRaw)['documents'] as Map<String, dynamic>).entries)
        e.key: DocumentDef.fromJson(e.key, e.value as Map<String, dynamic>)
    };

    // Every JSON file under content/schemes/ is a category file, discovered
    // through the asset manifest rather than a hardcoded list — so adding
    // content/schemes/employment.json is a content change, not a code change.
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = manifest
        .listAssets()
        .where((p) => p.startsWith('content/schemes/') && p.endsWith('.json'))
        .toList()
      ..sort();

    final all = <Scheme>[];
    for (final path in paths) {
      final raw = await rootBundle.loadString(path);
      all.addAll(((jsonDecode(raw)['schemes']) as List)
          .map((e) => Scheme.fromJson(e as Map<String, dynamic>)));
    }

    // The one place this filter lives. A scheme that closed two years ago sends
    // someone on a half-day walk to be turned away, so it is enforced here at
    // the source instead of being remembered on every screen.
    schemes = all.where((s) => s.status == SchemeStatus.active).toList();

    if (onboardingComplete) computeEligible();
    loaded = true;
    notifyListeners();
  }

  void _restore(Map<String, dynamic> saved) {
    if (saved['lang'] is String) lang = saved['lang'] as String;
    if (saved['hasSeenIntro'] is bool) {
      hasSeenIntro = saved['hasSeenIntro'] as bool;
    }
    // A signed-in Google account is a courtesy — a name and a face on a shared
    // family phone — never a gate. A missing or malformed entry simply means
    // nobody is signed in, which the whole app already copes with.
    auth.restore(GoogleAccount.fromJson(saved['account']));
    final storedProfiles = (saved['profiles'] as List?) ?? const [];
    if (storedProfiles.isNotEmpty) {
      profiles.clear();
      for (final raw in storedProfiles) {
        profiles.add(Profile.fromJson(raw as Map<String, dynamic>));
      }
    }
    final wanted = saved['activeProfileId'];
    activeProfileId = profiles.any((p) => p.id == wanted)
        ? wanted as String
        : profiles.first.id;
  }

  Future<void> _lastWrite = Future.value();

  /// The most recent save. Callers change state and move on — the UI must never
  /// wait on the disk — so await this when you need the write to have landed.
  Future<void> get saved => _lastWrite;

  Future<void> _persist() => _lastWrite = _store.write({
        'lang': lang,
        'hasSeenIntro': hasSeenIntro,
        'account': auth.account?.toJson(),
        'activeProfileId': activeProfileId,
        'profiles': profiles.map((p) => p.toJson()).toList(),
      });

  /// Writes the signed-in account to disk after [Auth] has changed it.
  ///
  /// [Auth] deliberately knows nothing about storage — it is about Google, not
  /// about this app's blob — so the screen that signs in or out calls this.
  void rememberAccount() {
    _persist();
    notifyListeners();
  }

  void setLang(String l) {
    lang = l;
    _persist();
    notifyListeners();
  }

  void toggleLang() => setLang(lang == 'mr' ? 'en' : 'mr');

  void markIntroSeen() {
    if (hasSeenIntro) return;
    hasSeenIntro = true;
    _persist();
    notifyListeners();
  }

  void answer(String field, dynamic value) {
    active.answers[field] = value;
    _persist();
    notifyListeners();
  }

  // ---- the two question steps ----

  /// Asked together on the "Your details" form.
  List<Question> get detailQuestions =>
      questions.where((q) => q.step == QuestionStep.details).toList();

  /// Asked one at a time, with a progress bar.
  List<Question> get onboardingQuestions =>
      questions.where((q) => q.step == QuestionStep.onboarding).toList();

  bool isAnswered(Question q) {
    final v = profile[q.field];
    return q.isMulti ? (v is List && v.isNotEmpty) : v != null;
  }

  /// The details form is done. The name is deliberately not part of this — it
  /// is a courtesy, not a fact the engine needs, and nobody should be stopped
  /// at the door for declining to type one.
  bool get detailsComplete =>
      profiles.isNotEmpty && detailQuestions.every(isAnswered);

  bool get onboardingComplete =>
      questions.isNotEmpty && profiles.isNotEmpty && questions.every(isAnswered);

  /// The DPDP erasure right, and the trust the whole app is asking for. Wipes
  /// the stored blob and every profile; the bundled content stays.
  Future<void> clearAllData() async {
    await _store.clear();
    resetInMemory();
  }

  /// Forgets everything about the user without touching storage.
  ///
  /// Split out of [clearAllData] for widget tests that reuse the global [app]:
  /// their saves are started inside a fake-async zone and may never settle, so
  /// awaiting the real erase would queue behind a Future that can no longer
  /// complete. Nothing in the app should call this — erasing must reach disk.
  @visibleForTesting
  void resetInMemory() {
    _seedFirstProfile();
    eligible = [];
    hasSeenIntro = false;
    // "Delete all my data" means the account too: the name and picture are the
    // only personal data the app ever took from outside the phone.
    auth.restore(null);
    notifyListeners();
  }

  // ---- shortlist, statuses, papers ----

  bool isSaved(String schemeId) => active.saved.contains(schemeId);

  void toggleSaved(String schemeId) {
    active.saved.contains(schemeId)
        ? active.saved.remove(schemeId)
        : active.saved.add(schemeId);
    _persist();
    notifyListeners();
  }

  List<Scheme> get savedSchemes =>
      schemes.where((s) => active.saved.contains(s.id)).toList();

  /// Closed windows are excluded: money from a scheme you can no longer apply
  /// to is not money, and the saved list is where someone plans around a real
  /// figure.
  int get savedYearlyTotal => savedSchemes
      .where((s) => s.isRecurring && !isExpired(s))
      .fold(0, (sum, s) => sum + s.annualValue);

  ApplicationStatus statusOf(String schemeId) =>
      active.statuses[schemeId] ?? ApplicationStatus.none;

  void setStatus(String schemeId, ApplicationStatus status) {
    if (status == ApplicationStatus.none) {
      active.statuses.remove(schemeId);
    } else {
      active.statuses[schemeId] = status;
      // Marking progress on a scheme implies you care about it.
      active.saved.add(schemeId);
    }
    _persist();
    notifyListeners();
  }

  bool hasDocument(String docId) => active.documents.contains(docId);

  void toggleDocument(String docId) {
    active.documents.contains(docId)
        ? active.documents.remove(docId)
        : active.documents.add(docId);
    _persist();
    notifyListeners();
  }

  List<DocumentDef> documentsFor(Scheme s) => s.documentsRequired
      .map((id) => documents[id])
      .whereType<DocumentDef>()
      .toList();

  /// How many of this scheme's papers the user has already ticked. Missing
  /// paperwork is the single biggest reason people fail at the counter, so the
  /// app says "you already have 4 of the 5" rather than listing five unknowns.
  int documentsHeldFor(Scheme s) =>
      s.documentsRequired.where(active.documents.contains).length;

  // ---- eligibility engine (mirrors content/README.md) ----

  bool _matches(Scheme s) {
    for (final entry in s.eligibility.entries) {
      final field = entry.key;
      final allowed = entry.value;
      if (field == 'situations') {
        final selected = (profile['situations'] as List?)?.cast<String>() ?? [];
        if (!selected.any(allowed.contains)) return false;
      } else {
        if (!allowed.contains(profile[field])) return false;
      }
    }
    return true;
  }

  void computeEligible() {
    // A shut window is filtered here rather than on each screen, for the same
    // reason `status` is filtered in load(): the cost of forgetting once is
    // somebody's wasted morning at a counter.
    eligible = schemes.where((s) => _matches(s) && !isExpired(s)).toList();
    // recurring cash first, then everything else
    eligible.sort((a, b) {
      if (a.isRecurring != b.isRecurring) return a.isRecurring ? -1 : 1;
      return b.annualValue.compareTo(a.annualValue);
    });
    notifyListeners();
  }

  /// Whether we would tell this person "you qualify" — which means both that
  /// they fit the rules and that there is still a window to apply in.
  bool isEligible(Scheme s) => _matches(s) && !isExpired(s);

  /// Fits the rules, ignoring whether the window is still open. The detail
  /// screen ticks criteria with this, so a closed scheme can still explain
  /// that the person did qualify — the deadline banner carries the bad news.
  bool matchesRules(Scheme s) => _matches(s);

  Question? _questionFor(String field) {
    for (final q in questions) {
      if (q.field == field) return q;
    }
    return null;
  }

  String _optionLabel(Question q, String value) {
    for (final o in q.options) {
      if (o.value == value) return tr(o.label);
    }
    return value;
  }

  /// Every rule this scheme applies, resolved against the active profile —
  /// the tick-or-cross list on the detail screen, and the basis for telling
  /// someone plainly why they narrowly missed.
  List<Criterion> criteriaFor(Scheme s) {
    final out = <Criterion>[];
    s.eligibility.forEach((field, allowed) {
      final q = _questionFor(field);
      if (q == null) return; // validator rejects this; never show a blank rule
      final labels = allowed.map((v) => _optionLabel(q, v)).toList();
      if (field == 'situations') {
        final selected = (profile['situations'] as List?)?.cast<String>() ?? [];
        final hit = selected.where(allowed.contains).toList();
        out.add(Criterion(
          field: field,
          question: q.text,
          allowedLabels: labels,
          userLabel: selected.isEmpty
              ? null
              : selected.map((v) => _optionLabel(q, v)).join(', '),
          met: hit.isNotEmpty,
        ));
      } else {
        final v = profile[field];
        out.add(Criterion(
          field: field,
          question: q.text,
          allowedLabels: labels,
          userLabel: v is String ? _optionLabel(q, v) : null,
          met: allowed.contains(v),
        ));
      }
    });
    return out;
  }

  List<Criterion> unmetFor(Scheme s) =>
      criteriaFor(s).where((c) => !c.met).toList();

  /// Schemes the user misses by exactly one rule. Worth surfacing: criteria
  /// change, and a person who knows they are one certificate away can act.
  List<Scheme> get nearMisses {
    if (!onboardingComplete) return const [];
    final out = schemes
        .where((s) =>
            !_matches(s) && !isExpired(s) && unmetFor(s).length == 1)
        .toList();
    out.sort((a, b) => b.annualValue.compareTo(a.annualValue));
    return out;
  }

  int get yearlyTotal => eligible
      .where((s) => s.isRecurring)
      .fold(0, (sum, s) => sum + s.annualValue);

  /// Grants that arrive once — a house, a marriage, a set of tools.
  ///
  /// Deliberately not folded into [yearlyTotal]: ₹1.32 lakh to build a house is
  /// not an income, and a person who plans a year around it as though it were
  /// has been misled by us rather than by the government.
  int get oneTimeTotal =>
      eligible.fold(0, (sum, s) => sum + s.oneTimeValue);

  /// Insurance ceilings. The least like money of the three — it never arrives,
  /// it only ever offsets a bill you would otherwise have paid. Adding ₹5 lakh
  /// of Ayushman cover to a pension would inflate the one number this whole app
  /// stakes its credibility on by an order of magnitude.
  int get coverTotal => eligible.fold(0, (sum, s) => sum + s.coverValue);

  /// The three kinds of money, in the order the design states them. Empty
  /// entries are kept: "one-time grants — ₹0" is information, and a breakdown
  /// whose rows come and go is a breakdown nobody learns to read.
  List<(String key, int value)> get moneyBreakdown => [
        ('recurring', yearlyTotal),
        ('oneTime', oneTimeTotal),
        ('cover', coverTotal),
      ];

  List<Scheme> get cashSchemes => eligible.where((s) => s.isRecurring).toList();
  List<Scheme> get otherBenefits =>
      eligible.where((s) => !s.isRecurring).toList();

  /// How many schemes sit in a category, counting the closed ones — the browse
  /// header says "31 schemes" about what the category *contains*, which is the
  /// number someone checks against what they heard on the radio.
  int countInCategory(String category) =>
      schemes.where((s) => s.category == category).length;

  /// Every scheme, ranked for the All Schemes tab: still-open first, and inside
  /// that the ones this person qualifies for, then by what they are worth.
  ///
  /// Partitioned rather than sorted on `isExpired` for the same reason as
  /// [_openFirst] — `List.sort` is not stable, and content order is a choice
  /// somebody made.
  List<Scheme> ranked(Iterable<Scheme> list) {
    int worth(Scheme s) =>
        s.annualValue > 0 ? s.annualValue : s.oneTimeValue;
    final open = list.where((s) => !isExpired(s)).toList()
      ..sort((a, b) {
        final ae = isEligible(a), be = isEligible(b);
        if (ae != be) return ae ? -1 : 1;
        return worth(b).compareTo(worth(a));
      });
    return [...open, ...list.where(isExpired)];
  }

  // ---- browsing ----

  /// Every category present in the content, in a stable order.
  List<String> get categories {
    final seen = schemes.map((s) => s.category).toSet().toList()..sort();
    return seen;
  }

  List<Scheme> inCategory(String category) =>
      _openFirst(schemes.where((s) => s.category == category).toList());

  /// Browsing still shows a scheme whose window has shut — somebody who heard
  /// the name on the radio should find it and be told plainly that it closed,
  /// rather than be left wondering whether the app simply doesn't have it.
  /// It just sinks below everything they can still act on.
  /// Partitioned rather than sorted, because `List.sort` is not stable — a
  /// comparator that calls everything open "equal" would still shuffle the
  /// content order, and the order schemes appear in a category file is a
  /// choice someone made.
  List<Scheme> _openFirst(List<Scheme> list) {
    final t = today;
    return [
      ...list.where((s) => !s.isExpiredOn(t)),
      ...list.where((s) => s.isExpiredOn(t)),
    ];
  }

  /// Plain substring search over what the user can actually see, plus tags.
  /// Deliberately not fuzzy: a wrong match here costs someone a trip.
  List<Scheme> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _openFirst(schemes.where((s) {
      final haystack = [
        tr(s.short),
        tr(s.name),
        tr(s.summary),
        tr(s.benefit),
        ...s.tags,
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList());
  }

  // ---- helpers ----
  static const _dev = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];

  /// Localize digits to Devanagari when in Marathi.
  String digits(String s) {
    if (lang != 'mr') return s;
    return s.replaceAllMapped(RegExp(r'[0-9]'), (m) => _dev[int.parse(m[0]!)]);
  }

  /// Group an int the Indian way (e.g. 28500 -> 28,500) then localize digits.
  String rupees(int n) {
    final str = n.toString();
    final buf = StringBuffer();
    final len = str.length;
    for (int i = 0; i < len; i++) {
      final fromEnd = len - i;
      buf.write(str[i]);
      if (fromEnd > 3 && (fromEnd - 3) % 2 == 1) buf.write(',');
    }
    return '₹${digits(buf.toString())}';
  }

  /// A date the way someone reads it aloud — "8 August 2026" / "८ ऑगस्ट २०२६".
  String formatDate(DateTime d) {
    const en = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'];
    const mr = ['जानेवारी', 'फेब्रुवारी', 'मार्च', 'एप्रिल', 'मे', 'जून',
      'जुलै', 'ऑगस्ट', 'सप्टेंबर', 'ऑक्टोबर', 'नोव्हेंबर', 'डिसेंबर'];
    final month = (lang == 'mr' ? mr : en)[d.month - 1];
    return '${digits('${d.day}')} $month ${digits('${d.year}')}';
  }

  /// Pick the current-language string from a {en, mr} map.
  String tr(Map<String, String> m) => m[lang] ?? m['en'] ?? '';
  List<String> trList(Map<String, List<String>> m) => m[lang] ?? m['en'] ?? [];

  /// Shorthand for the many `app.lang == 'mr' ? … : …` sites.
  String t(String en, String mr) => lang == 'mr' ? mr : en;
}

/// Global instance (kept simple for a first build).
final app = AppState();
