import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../auth.dart';
import '../logo.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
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
        body: LayoutBuilder(
          builder: (context, box) {
            // The sky takes most of the screen, leaving the ground just enough
            // for the two buttons and the lines under them. Sized generously
            // on purpose: anything less and a band of bare sand opens up
            // between the mark and the buttons, which reads as a gap rather
            // than as space.
            final skyHeight = (box.maxHeight * 0.53).clamp(280.0, 500.0);
            // The ground fills whatever is left, so the buttons sit on the
            // bottom edge on a tall phone. Expressed as a minimum rather than
            // an Expanded: this whole page scrolls, so its height is unbounded
            // and nothing here may try to fill infinity.
            final groundMin = (box.maxHeight - skyHeight).clamp(0.0, 2000.0);
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Sky(height: skyHeight, entry: _entry, index: _tagline),
                  SafeArea(top: false, child: _ground(context, groundMin)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _ground(BuildContext context, double minHeight) {
    final c = AppColors.of(context);
    return PagePad(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            _Rise(
              entry: _entry,
              start: 0.45,
              child: _GoogleButton(busy: auth.busy, onTap: _google),
            ),
            if (_note != null) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  _note!,
                  textAlign: TextAlign.center,
                  style: AppText.label(context, color: c.coralDeep),
                ),
              ),
            ],
            const SizedBox(height: 10),
            _Rise(
              entry: _entry,
              start: 0.55,
              child: _SecondaryButton(
                label: app.t(
                  'Continue without an account',
                  'खात्याशिवाय पुढे जा',
                ),
                onTap: _enter,
              ),
            ),
            const SizedBox(height: 18),
            _Rise(
              entry: _entry,
              start: 0.66,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _TrustChip(
                    icon: Icons.lock_outline,
                    label: app.t(
                        'Nothing leaves this phone', 'काहीही हा फोन सोडत नाही'),
                  ),
                  _TrustChip(
                    icon: Icons.wifi_off_outlined,
                    label: app.t('Works offline', 'ऑफलाइन चालतं'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Rise(
              entry: _entry,
              start: 0.72,
              child: Text(
                app.t(
                  'Signing in only puts your name on your answers. It is never required.',
                  'साइन इन केल्याने फक्त तुमचं नाव तुमच्या उत्तरांवर येतं. ते कधीच आवश्यक नाही.',
                ),
                textAlign: TextAlign.center,
                style: AppText.micro(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dawn behind the mark: a warm gradient, a soft glow, and one curve that
/// hands the screen over to the sand below.
///
/// There are deliberately no hills here. The logo already carries a sun over
/// two furrows; repeating them in the background would make the mark compete
/// with its own setting.
class _Sky extends StatelessWidget {
  final double height;
  final AnimationController entry;
  final int index;

  const _Sky({required this.height, required this.entry, required this.index});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (en, mr) = _taglines[index];

    // A minimum rather than a fixed height: at 200% system text the name and
    // the tagline need more room than any fixed sky would give them, and the
    // page scrolls, so the sky is free to grow instead of clipping them.
    return ConstrainedBox(
      // minWidth as well as minHeight: a Stack takes its size from its largest
      // non-positioned child, and the mark is narrower than the screen —
      // without this the dawn would be painted in a column down the middle
      // instead of edge to edge.
      constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
      child: Stack(
        // Centres the mark in whatever height the sky ends up with. Laid out
        // as a stack rather than a column with the toggle above it, so the
        // toggle can sit in its corner without shifting the mark off centre.
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _DawnPainter(ground: c.screen)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: entry,
                    builder: (context, _) => MajhaLabhLogo(
                      (height * 0.30).clamp(96.0, 140.0),
                      riseProgress: Curves.easeOutCubic.transform(
                        (entry.value / 0.55).clamp(0.0, 1.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _Rise(
                    entry: entry,
                    start: 0.28,
                    child: const MajhaLabhWordmark(
                      markSize: 52,
                      stacked: true,
                      showMark: false,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Rise(
                    entry: entry,
                    start: 0.36,
                    child: AnimatedSwitcher(
                      duration: Motion.duration(context, Motion.slow),
                      child: Text(
                        app.t(en, mr),
                        key: ValueKey(index),
                        textAlign: TextAlign.center,
                        style: AppText.serif(context, size: 18, color: c.ink2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DawnPainter extends CustomPainter {
  /// The surface the screen continues in below, so the closing curve matches it
  /// exactly instead of being a near-miss that shows as a seam.
  final Color ground;
  const _DawnPainter({required this.ground});

  static const _top = Color(0xFFF9F6EF);
  static const _mid = Color(0xFFF6E4C2);
  static const _low = Color(0xFFEFCB93);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_top, _mid, _low],
          stops: [0, 0.58, 1],
        ).createShader(rect),
    );

    // Warmth gathering behind the mark, so the gradient does not read as a flat
    // band of colour.
    final glowCentre = Offset(size.width / 2, size.height * 0.42);
    canvas.drawCircle(
      glowCentre,
      size.width * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE6B4).withValues(alpha: 0.75),
            const Color(0xFFFFE6B4).withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: glowCentre, radius: size.width * 0.62),
        ),
    );

    // One shallow curve closing the sky. Shallow on purpose: a deep arc would
    // read as a hill and start a landscape the mark has already drawn.
    final hand = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height - 26)
      ..cubicTo(
        size.width * 0.3,
        size.height - 52,
        size.width * 0.7,
        size.height - 52,
        size.width,
        size.height - 26,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(hand, Paint()..color = ground);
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

class _TrustChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TrustChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: c.sageDeep),
          const SizedBox(width: 6),
          // Flexible, not a bare Text: at 200% system text one chip is wider
          // than a 360px phone, and it has to wrap rather than overflow.
          Flexible(child: Text(label, style: AppText.label(context))),
        ],
      ),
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
