import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything MajhaLabh remembers between launches.
///
/// One JSON blob under one key, carrying its own [schemaVersion]. A blob
/// written by a different version is discarded rather than half-read — a
/// returning user re-answers seven questions, which costs two minutes; a crash
/// loop on a shape we don't understand costs them the app.
///
/// This is deliberately dumb: it moves a map to disk and back. [AppState] owns
/// what the keys mean, so the stored shape can grow (shortlist, application
/// statuses, extra profiles) without touching this file.
///
/// Nothing here leaves the phone. The profile holds caste, income, disability
/// and widowhood answers — sensitive personal data under the DPDP Act — so the
/// only copy lives in the app's private storage, and [clear] really deletes it.
class Store {
  static const _key = 'majhalabh';

  /// Bump only when the stored shape changes incompatibly. Adding a new
  /// optional key is not a bump; renaming or re-typing an existing one is.
  ///
  /// v2 moved the single `profile` map into a `profiles` list, so that one
  /// phone can check for a whole household.
  static const schemaVersion = 2;

  SharedPreferences? _prefs;
  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  /// Every write and erase runs through this chain, one at a time.
  ///
  /// Callers fire and forget — [AppState] saves on each answer without
  /// awaiting — so without serialising, two saves could land out of order and
  /// the older one would win. Worse, a save already in flight could land after
  /// "delete all my data" and put the answers back. Queueing makes the order on
  /// disk the order the user made their changes.
  Future<void> _queue = Future.value();

  Future<void> _enqueue(Future<void> Function(SharedPreferences) op) {
    final next = _queue.then((_) async => op(await _p));
    // The chain must survive a failed write, or every later save is dropped.
    _queue = next.then((_) {}, onError: (_) {});
    return next;
  }

  /// The saved blob, or an empty map on first run, on a version mismatch, or
  /// if what's on disk no longer parses. Waits for any queued write, so a read
  /// never returns a value the app has already replaced.
  Future<Map<String, dynamic>> read() async {
    await _queue;
    final raw = (await _p).getString(_key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};
      if (decoded['v'] != schemaVersion) return {};
      return decoded;
    } on FormatException {
      return {};
    }
  }

  Future<void> write(Map<String, dynamic> data) => _enqueue((p) async {
        await p.setString(_key, jsonEncode({...data, 'v': schemaVersion}));
      });

  /// Backs the "delete all my data" control. Under DPDP that is the user's
  /// right, so this removes the key outright rather than blanking fields — and
  /// queues behind any pending write, so nothing can be resurrected after it.
  Future<void> clear() => _enqueue((p) async {
        await p.remove(_key);
      });
}
