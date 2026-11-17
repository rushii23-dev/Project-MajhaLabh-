import 'package:flutter/material.dart';

/// Signing in to MajhaLabh, and the seam where a real provider is plugged in.
///
/// **Signing in is optional and always will be.** The eligibility engine runs
/// on the device against bundled content; it has never needed an account and
/// does not gain one here. A Google account buys exactly one thing — a name and
/// a picture at the top of the app, so a shared family phone can tell whose
/// answers are on screen. Everything still works, in full, for someone who taps
/// "continue without an account", and the welcome screen says so in those
/// words.
///
/// ### Wiring up the real thing
///
/// Nothing in this file imports Firebase, so the project builds and the tests
/// run with no `google-services.json` and no Firebase console account. When you
/// are ready:
///
/// 1. add `firebase_core`, `firebase_auth` and `google_sign_in` to
///    `pubspec.yaml`;
/// 2. create the Firebase project, register the Android app and its SHA-1, and
///    drop `google-services.json` into `android/app/`;
/// 3. write a class that implements [GoogleSignInProvider] and calls them;
/// 4. assign it once, before `runApp`:
///    `auth.provider = FirebaseGoogleProvider();`
///
/// No screen changes. [Auth.isAvailable] flips to true on its own and the
/// button stops explaining that sign-in is not set up yet.
class GoogleAccount {
  final String name;
  final String email;

  /// `null` when the provider gave us no picture, which is common.
  final String? photoUrl;

  const GoogleAccount({
    required this.name,
    required this.email,
    this.photoUrl,
  });

  /// The one letter used for the avatar when there is no [photoUrl]. Taken by
  /// code point rather than by `substring(0, 1)`, so a Devanagari name does not
  /// lose its vowel sign to a half-character.
  String get initial {
    final source = name.trim().isNotEmpty ? name.trim() : email.trim();
    if (source.isEmpty) return '?';
    return String.fromCharCode(source.runes.first).toUpperCase();
  }

  Map<String, dynamic> toJson() =>
      {'name': name, 'email': email, 'photoUrl': photoUrl};

  /// Returns null for anything that is not a complete stored account, so a
  /// half-written blob logs the user out rather than crashing the app.
  static GoogleAccount? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final email = raw['email'];
    if (name is! String || email is! String) return null;
    final photo = raw['photoUrl'];
    return GoogleAccount(
      name: name,
      email: email,
      photoUrl: photo is String ? photo : null,
    );
  }
}

/// Thrown when sign-in is asked for before a provider has been installed.
/// The welcome screen catches it and shows a plain sentence.
class AuthUnavailable implements Exception {
  const AuthUnavailable();
}

/// The seam. Implement this over Firebase Auth + Google Sign-In; see the file
/// comment above.
abstract class GoogleSignInProvider {
  /// Returns the signed-in account, or `null` if the user backed out of the
  /// Google sheet. Throws on a real failure.
  Future<GoogleAccount?> signIn();

  Future<void> signOut();
}

/// App-wide sign-in state. A [ChangeNotifier] like [AppState], so the screens
/// listen to it the same way.
class Auth extends ChangeNotifier {
  Auth();

  /// Install a real provider here before `runApp`. While it is null the app is
  /// fully usable; only the Google button is inert.
  GoogleSignInProvider? provider;

  /// Whether a provider has been installed. Drives the button's explanatory
  /// line rather than hiding the button, so the screen looks the same in a
  /// classroom demo as it will in the store build.
  bool get isAvailable => provider != null;

  GoogleAccount? _account;
  GoogleAccount? get account => _account;
  bool get isSignedIn => _account != null;

  bool _busy = false;
  bool get busy => _busy;

  /// Restores the account read back from the device on launch. Does not notify:
  /// this runs inside [AppState.load], before the first frame.
  void restore(GoogleAccount? account) => _account = account;

  /// Returns true when an account was signed in, false when the user dismissed
  /// the Google sheet. Throws [AuthUnavailable] if no provider is installed.
  Future<bool> signInWithGoogle() async {
    final p = provider;
    if (p == null) throw const AuthUnavailable();
    if (_busy) return false;

    _busy = true;
    notifyListeners();
    try {
      final account = await p.signIn();
      if (account == null) return false;
      _account = account;
      return true;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Signing out drops the name and picture. It does not touch the profiles,
  /// the answers or the ticked documents — those were never tied to the
  /// account, and losing them would punish someone for signing out.
  Future<void> signOut() async {
    try {
      await provider?.signOut();
    } finally {
      _account = null;
      notifyListeners();
    }
  }
}

/// The single instance, mirroring `app` in `app_state.dart`.
final auth = Auth();

/// Google's four-colour G, drawn rather than shipped as an asset.
///
/// Google's branding guidelines require the mark to keep its own colours on its
/// own white field — it is the one place in this app where the palette does not
/// apply.
class GoogleG extends StatelessWidget {
  final double size;
  const GoogleG({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _GoogleGPainter()),
      );
}

class _GoogleGPainter extends CustomPainter {
  static const _red = Color(0xFFEA4335);
  static const _blue = Color(0xFF4285F4);
  static const _yellow = Color(0xFFFBBC05);
  static const _green = Color(0xFF34A853);

  /// Google's own 48×48 artboard, so the proportions are theirs and not a
  /// redraw by eye.
  static const _design = 48.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _design);

    void part(String d, Color color) {
      canvas.drawPath(
        _parse(d),
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }

    part(
      'M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 '
      '14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z',
      _red,
    );
    part(
      'M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 '
      '5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z',
      _blue,
    );
    part(
      'M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 '
      '16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z',
      _yellow,
    );
    part(
      'M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 '
      '2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z',
      _green,
    );

    canvas.restore();
  }

  /// The mark is fixed artwork: same four paths, same four colours, every
  /// frame.
  @override
  bool shouldRepaint(_GoogleGPainter oldDelegate) => false;

  /// A deliberately small SVG path reader: enough for the four commands
  /// Google's mark uses (M, C/c, L/l, H/h, V/v, A/a as a line, Z), and no more.
  /// Keeping it here avoids pulling in an SVG package for one 48px logo.
  static Path _parse(String d) {
    final path = Path();
    final tokens = RegExp(r'[MmLlHhVvCcSsZz]|-?\d*\.?\d+')
        .allMatches(d)
        .map((m) => m[0]!)
        .toList();

    var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
    var i = 0;
    var command = '';

    double num() => double.parse(tokens[i++]);

    while (i < tokens.length) {
      final token = tokens[i];
      if (RegExp(r'^[A-Za-z]$').hasMatch(token)) {
        command = token;
        i++;
      }
      final relative = command.toLowerCase() == command;

      switch (command.toUpperCase()) {
        case 'M':
          final dx = num(), dy = num();
          x = relative ? x + dx : dx;
          y = relative ? y + dy : dy;
          path.moveTo(x, y);
          startX = x;
          startY = y;
          // A second coordinate pair after M is an implicit lineto.
          command = relative ? 'l' : 'L';
        case 'L':
          final dx = num(), dy = num();
          x = relative ? x + dx : dx;
          y = relative ? y + dy : dy;
          path.lineTo(x, y);
        case 'H':
          final dx = num();
          x = relative ? x + dx : dx;
          path.lineTo(x, y);
        case 'V':
          final dy = num();
          y = relative ? y + dy : dy;
          path.lineTo(x, y);
        case 'C':
          final x1 = num(), y1 = num(), x2 = num(), y2 = num();
          final dx = num(), dy = num();
          path.cubicTo(
            relative ? x + x1 : x1,
            relative ? y + y1 : y1,
            relative ? x + x2 : x2,
            relative ? y + y2 : y2,
            relative ? x + dx : dx,
            relative ? y + dy : dy,
          );
          x = relative ? x + dx : dx;
          y = relative ? y + dy : dy;
        case 'Z':
          path.close();
          x = startX;
          y = startY;
        default:
          i++;
      }
    }
    return path;
  }
}
