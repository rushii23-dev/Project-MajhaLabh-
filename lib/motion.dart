import 'package:flutter/material.dart';

/// Movement in MajhaLabh has to earn its place: an animation either **explains**
/// something (where a screen came from, that a list is arriving) or **rewards**
/// something (the reveal). If it does neither, it is not here.
///
/// Two hard rules, both about the phone in the user's hand:
///   * nothing runs longer than 400ms, and nothing blocks a tap;
///   * if the system asks for reduced motion, everything collapses to a cut.
class Motion {
  const Motion._();

  static const fast = Duration(milliseconds: 180);
  static const normal = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 380);

  /// Stagger between scheme cards. Small enough to read as one movement.
  static const stagger = Duration(milliseconds: 40);

  /// Stop staggering after this many cards. Beyond it the wait stops feeling
  /// like arrival and starts feeling like lag — and on a long list the last
  /// card would be a second late.
  static const staggerCap = 6;

  /// Whether the user has asked the system to cut animation. Honouring this is
  /// not a nicety: motion triggers nausea and migraine for some people, and
  /// this app is meant to be usable by everyone it is written for.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration duration(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;

  /// The app's screen transition: a gentle rise and fade, not Material's slide.
  /// Under reduced motion it becomes a plain cut.
  static Route<T> route<T>(Widget page) => PageRouteBuilder<T>(
        transitionDuration: normal,
        reverseTransitionDuration: fast,
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (context, animation, _, child) {
          if (reduced(context)) return child;
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.035),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

/// Fades and lifts a list item into place, delayed by its position.
///
/// Used for the scheme list, where the stagger says "these are arriving for
/// you" — the one moment in the app where a list is the answer to a question.
class StaggerIn extends StatelessWidget {
  final int index;
  final Widget child;
  const StaggerIn({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final delay = Motion.stagger * index.clamp(0, Motion.staggerCap);
    return TweenAnimationBuilder<double>(
      // Keyed by index so a rebuilt list doesn't replay from the start.
      key: ValueKey('stagger-$index'),
      tween: Tween(begin: 0, end: 1),
      duration: Motion.slow + delay,
      curve: Interval(
        delay.inMilliseconds / (Motion.slow + delay).inMilliseconds,
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Shrinks very slightly while held. The whole job is to confirm the tap landed
/// — on a cheap phone with a slow screen, that reassurance is the difference
/// between one tap and four.
class PressResponse extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final BorderRadius borderRadius;
  const PressResponse({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(15)),
  });

  @override
  State<PressResponse> createState() => _PressResponseState();
}

class _PressResponseState extends State<PressResponse> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down && !reduced ? 0.975 : 1,
        duration: Motion.fast,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
