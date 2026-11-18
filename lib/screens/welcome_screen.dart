import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../auth.dart';
import '../logo.dart';
import '../motion.dart';
import '../theme.dart';
import 'details_screen.dart';

/// The first screen, and now the only one before the questions.
///
/// It replaces the three-slide tutorial. Nobody reads a tutorial for an app
/// they have not decided to trust yet, and three swipes stood between a person
/// and the one thing they came for. This says what the app is, offers a way in,
/// and gets out of the way.
///
/// Two doors, both real:
///   * **Sign in with Google** — a name and a face at the top of the app, which
///     is what makes a shared family phone legible. Wiring in
///     [GoogleSignInProvider] is the only step; see `lib/auth.dart`.
///   * **Continue without an account** — the full app, nothing withheld.
///
/// The second door is not a consolation prize and is not styled like one. The
/// eligibility engine runs on the device against bundled content; an account
/// buys a label, never a feature.
///
/// There is no language toggle here. The app opens in English, and Marathi is
/// one tap away on the profile screen — a switch floating in the corner of the
/// first screen asked a question before the screen had said anything, and it
/// was the first thing anyone's eye went to.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

/// What the app is, in one line, three ways. They rotate rather than stack, so
/// the screen stays quiet; each is true on its own.
const _taglines = <(String, String)>[
  (
    'Find what is already yours.',
    'जे आधीच तुमचं आहे ते शोधा.',
  ),
  (
    'A few questions. One number.',
    'काही प्रश्न. एक आकडा.',
  ),
  (
    'Works without internet.',
    'इंटरनेटशिवाय चालतं.',
  ),
];

const _cycle = Duration(seconds: 4);

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  Timer? _taglineTimer;
  int _tagline = 0;

  /// Set while the Google sheet is open, or when sign-in could not be offered.
  /// A plain sentence under the button, never a dialog.
  String? _note;

  @override
  void initState() {
    super.initState();
    // MediaQuery is not readable yet, so the entry animation starts here and
    // didChangeDependencies pins it to its end state if the user has asked the
    // system for reduced motion.
    _entry.forward();
    // Through the three lines once, then it rests on the last. Deliberately
    // finite: a tagline that rotates for as long as the screen is open is an
    // animation that never ends, which means a screen that never settles —
    // bad for a reader who has stopped reading, and it would hang every
    // `pumpAndSettle` in the test suite.
    _taglineTimer = Timer.periodic(_cycle, (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _tagline++);
      if (_tagline >= _taglines.length - 1) timer.cancel();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _taglineTimer?.cancel();
      _taglineTimer = null;
      _entry.value = 1;
    }
  }

  @override
  void dispose() {
    _taglineTimer?.cancel();
    _entry.dispose();
    super.dispose();
  }

  /// Both doors end here: remember that the welcome has been seen, then go to
  /// the questions.
  void _enter() {
    app.markIntroSeen();
    Navigator.of(context).pushReplacement(Motion.route(const DetailsScreen()));
  }

  Future<void> _google() async {
    setState(() => _note = null);
    try {
      final signedIn = await auth.signInWithGoogle();
      if (!mounted) return;
      // The user backing out of Google's own sheet is not an error, so it is
      // not reported as one — they are simply still on this screen.
      if (!signedIn) return;
      app.rememberAccount();
      _enter();
    } on AuthUnavailable {
      if (!mounted) return;
      setState(() => _note = app.t(
            'Google sign-in is not set up in this build. You can continue without an account — nothing is missing.',
            'या आवृत्तीत Google साइन इन सुरू केलेलं नाही. खात्याशिवाय पुढे जाऊ शकता — काहीही कमी नाही.',
          ));
    } catch (_) {
      if (!mounted) return;
      setState(() => _note = app.t(
            'Could not sign in. You can continue without an account.',
            'साइन इन होऊ शकलं नाही. तुम्ही खात्याशिवाय पुढे जाऊ शकता.',
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return AnimatedBuilder(
      // Rebuilds for the language toggle and for Auth's busy flag.
      animation: Listenable.merge([app, auth]),
      builder: (context, _) => Scaffold(
        backgroundColor: c.screen,
        // One fixed page. Nothing here scrolls: the brand takes whatever
        // height is left above the buttons and scales itself down to fit,
        // so a short phone gets a smaller logo rather than a scroll bar.
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _DawnPainter(ground: c.screen)),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                    // The one exception: with the system text size turned
                    // far up, the buttons alone are taller than a small
                    // phone, and a page that scrolls beats buttons that are
                    // cut off.
                    child: MediaQuery.textScalerOf(context).scale(10) > 14
                        ? SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: 240, child: _brand(context)),
                                _actions(context),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _brand(context)),
                              _actions(context),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Logo, name and the rotating line, centred in the space above the
  /// buttons and shrunk as a unit if that space is short.
  Widget _brand(BuildContext context) {
    final c = AppColors.of(context);
    final (en, mr) = _taglines[_tagline];
    return LayoutBuilder(
      builder: (context, box) {
        final logo = (box.maxHeight * 0.36).clamp(84.0, 150.0);
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: box.maxWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _entry,
                    builder: (context, _) => MajhaLabhLogo(
                      logo,
                      riseProgress: Curves.easeOutCubic.transform(
                        (_entry.value / 0.55).clamp(0.0, 1.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _Rise(
                    entry: _entry,
                    start: 0.28,
                    child: const MajhaLabhWordmark(
                      markSize: 52,
                      stacked: true,
                      showMark: false,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Rise(
                    entry: _entry,
                    start: 0.36,
                    child: SizedBox(
                      height: 52,
                      child: AnimatedSwitcher(
                        duration: Motion.duration(context, Motion.slow),
                        child: Text(
                          app.t(en, mr),
                          key: ValueKey(_tagline),
                          textAlign: TextAlign.center,
                          style:
                              AppText.serif(context, size: 19, color: c.ink2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// The two doors and the one line of reassurance under them.
  Widget _actions(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rise(
          entry: _entry,
          start: 0.45,
          child: _GoogleButton(busy: auth.busy, onTap: _google),
        ),
        if (_note != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              _note!,
              textAlign: TextAlign.center,
              style: AppText.micro(context, color: c.coralDeep),
            ),
          ),
        ],
        const SizedBox(height: 12),
        _Rise(
          entry: _entry,
          start: 0.55,
          child: _SecondaryButton(
            label: app.t('Continue without an account', 'खात्याशिवाय पुढे जा'),
            onTap: _enter,
          ),
        ),
        const SizedBox(height: 18),
        _Rise(
          entry: _entry,
          start: 0.66,
          child: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 4,
                children: [
                  _TrustItem(
                    icon: Icons.lock_outline,
                    label: app.t(
                        'Nothing leaves this phone', 'काहीही हा फोन सोडत नाही'),
                  ),
                  _TrustItem(
                    icon: Icons.wifi_off_outlined,
                    label: app.t('Works offline', 'ऑफलाइन चालतं'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                app.t('Signing in is never required.',
                    'साइन इन कधीच आवश्यक नाही.'),
                textAlign: TextAlign.center,
                style: AppText.micro(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A soft dawn over the whole page: cream at the top, warming towards the
/// sand at the bottom, with a glow gathered behind the mark.
class _DawnPainter extends CustomPainter {
  /// The surface the page settles into at the bottom edge.
  final Color ground;
  const _DawnPainter({required this.ground});

  static const _top = Color(0xFFFBF8F2);
  static const _mid = Color(0xFFF6E7CB);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_top, _mid, ground],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );

    final glowCentre = Offset(size.width / 2, size.height * 0.32);
    final r = size.shortestSide * 0.7;
    canvas.drawCircle(
      glowCentre,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE2A8).withValues(alpha: 0.7),
            const Color(0xFFFFE2A8).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCentre, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_DawnPainter old) => old.ground != ground;
}

/// Google's button, to Google's shape: white field, their own four-colour mark,
/// a hairline border rather than a shadow.
class _GoogleButton extends StatelessWidget {
  final bool busy;
  final VoidCallback onTap;
  const _GoogleButton({required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: !busy,
      label: app.t('Sign in with Google', 'Google ने साइन इन करा'),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: busy ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFDADCE0)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF4285F4),
                    ),
                  )
                else
                  const GoogleG(),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    busy
                        ? app.t('Signing in…', 'साइन इन होत आहे…')
                        : app.t('Sign in with Google', 'Google ने साइन इन करा'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF1F1F1F),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The second door. Outlined rather than filled, but the same size and the same
/// weight of type as the first — this is an equal choice, not a way out.
class _SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SecondaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: c.line2, width: 1.4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: c.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 18, color: c.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TrustItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c.sageDeep),
        const SizedBox(width: 5),
        Flexible(child: Text(label, style: AppText.label(context))),
      ],
    );
  }
}

/// Fades and lifts [child] into place once, beginning at [start] along the
/// entry animation. Under reduced motion [AnimationController.value] is pinned
/// at 1, so this collapses to a plain build with no opacity or transform.
class _Rise extends StatelessWidget {
  final AnimationController entry;
  final double start;
  final Widget child;
  const _Rise({required this.entry, required this.start, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: entry,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(
          ((entry.value - start) / (1 - start)).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: t,
          child: Transform.translate(
              offset: Offset(0, 16 * (1 - t)), child: child),
        );
      },
      child: child,
    );
  }
}
