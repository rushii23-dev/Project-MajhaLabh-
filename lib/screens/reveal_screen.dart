import 'package:flutter/material.dart';
import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_shell.dart';

/// The emotional peak of the app: the moment a person finds out they are owed
/// money.
///
/// The restraint here is the point. This is somebody's rent, not a jackpot, so
/// there is no confetti, no bounce and nothing that pops — the card rises,
/// light passes over it once, and the figure settles. The tone to aim for is a
/// bank statement that happens to carry good news.
///
/// It runs as one sequence on a single controller, in beats:
///
/// | ms | what |
/// | --- | --- |
/// | 0–560 | the card lifts and fades in, its shadow deepening under it |
/// | 260–1500 | the figure counts up, decelerating hard into its final value |
/// | 620–1320 | a single sheen crosses the card, left to right |
/// | 1100–1500 | the lines beneath, then the button, arrive |
///
/// This is the one screen allowed to run past 400ms, and even here nothing
/// blocks a tap: the button is live from the first frame. Under reduced motion
/// the whole thing collapses to its finished state.
class RevealScreen extends StatefulWidget {
  const RevealScreen({super.key});
  @override
  State<RevealScreen> createState() => _RevealScreenState();
}

/// One timeline, read by every part of the screen, so the beats cannot drift
/// apart as the code changes.
class _Beat {
  const _Beat._();
  static const total = Duration(milliseconds: 1500);

  static Animation<double> _span(Animation<double> parent, int from, int to,
      {Curve curve = Curves.easeOutCubic}) {
    const ms = 1500.0;
    return CurvedAnimation(
        parent: parent, curve: Interval(from / ms, to / ms, curve: curve));
  }

  static Animation<double> lift(Animation<double> p) => _span(p, 0, 560);
  static Animation<double> sheen(Animation<double> p) =>
      _span(p, 620, 1320, curve: Curves.easeInOut);
  static Animation<double> settle(Animation<double> p) => _span(p, 1100, 1500);

  /// easeOutExpo, not easeOutCubic: the figure should arrive at speed and then
  /// brake, which reads as precision. A linear climb reads as a slot machine.
  static Animation<double> count(Animation<double> p) =>
      _span(p, 260, 1500, curve: Curves.easeOutExpo);
}

class _RevealScreenState extends State<RevealScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: _Beat.total);
  late final Animation<double> _count = _Beat.count(_c);
  late final Animation<double> _lift = _Beat.lift(_c);
  late final Animation<double> _sheen = _Beat.sheen(_c);
  late final Animation<double> _settle = _Beat.settle(_c);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (Motion.reduced(context)) {
        _c.value = 1; // straight to the figure, no count-up
        return;
      }
      // A held beat before it begins. The pause is what makes the reveal feel
      // deliberate rather than like a screen that was slow to load.
      Future.delayed(const Duration(milliseconds: 240),
          () => mounted ? _c.forward() : null);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final count = app.eligible.length;
        final found = count > 0;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            automaticallyImplyLeading: false,
            actions: const [LangToggle()],
          ),
          body: SafeArea(
            child: PagePad(
              scrollable: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.t('Namaskar', 'नमस्कार'),
                      style: AppText.label(context)),
                  const SizedBox(height: 18),
                  _RevealCard(
                    count: _count,
                    lift: _lift,
                    sheen: _sheen,
                    total: app.yearlyTotal,
                  ),
                  const SizedBox(height: 20),
                  _SettleIn(
                    t: _settle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  Text(
                    found
                        ? app.t('We found $count schemes for you.',
                            'तुमच्यासाठी ${app.digits('$count')} योजना सापडल्या.')
                        : app.t('We did not find a match yet.',
                            'अजून कोणतीही योजना जुळली नाही.'),
                    style: AppText.bodyText(context, size: 17),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    found
                        // The big number is the most consequential thing this
                        // app says. When the figures behind it have not been
                        // confirmed recently, that is not a footnote.
                        ? (app.eligibleTotalIsUnverified
                            ? app.t(
                                'This is an estimate based on your answers, and some of these amounts have not been checked against the official sites recently. Confirm each one before you count on the money.',
                                'हा तुमच्या उत्तरांवर आधारित अंदाज आहे, आणि यातील काही रकमा अलीकडे अधिकृत संकेतस्थळांवर तपासलेल्या नाहीत. पैशांवर भरवसा ठेवण्याआधी प्रत्येक योजना तपासा.')
                            : app.t(
                                'These are estimates based on your answers. Check each one on its official site before you apply.',
                                'ही तुमच्या उत्तरांवर आधारित अंदाजे माहिती आहे. अर्ज करण्यापूर्वी प्रत्येक योजना तिच्या अधिकृत संकेतस्थळावर तपासा.'))
                        : app.t(
                            'We only have ${app.schemes.length} schemes so far. Browse them all, or change an answer.',
                            'आमच्याकडे सध्या ${app.digits('${app.schemes.length}')} योजना आहेत. सर्व बघा, किंवा एखादं उत्तर बदला.'),
                    style: AppText.label(context),
                  ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Deliberately outside the settle: the way on is live from
                  // the first frame. No animation in this app is ever allowed
                  // to hold somebody up.
                  SizedBox(
                    width: double.infinity,
                    child: PillButton(
                      label: app.t('See my schemes', 'माझ्या योजना बघा'),
                      onTap: () => Navigator.of(context)
                          .pushReplacement(Motion.route(const HomeShell())),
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
}

/// Fades and lifts a block into place at the end of the sequence.
class _SettleIn extends StatelessWidget {
  final Animation<double> t;
  final Widget child;
  const _SettleIn({required this.t, required this.child});

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return AnimatedBuilder(
      animation: t,
      builder: (context, child) => Opacity(
        opacity: t.value,
        child: Transform.translate(
            offset: Offset(0, 10 * (1 - t.value)), child: child),
      ),
      child: child,
    );
  }
}

class _RevealCard extends StatelessWidget {
  final Animation<double> count, lift, sheen;
  final int total;
  const _RevealCard({
    required this.count,
    required this.lift,
    required this.sheen,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final reduced = Motion.reduced(context);

    return AnimatedBuilder(
      animation: lift,
      builder: (context, child) {
        if (reduced) return child!;
        final t = lift.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - t)),
            // A very small scale settle. Any more and it bounces, and a
            // bounce would make this feel like a prize draw.
            child: Transform.scale(scale: 0.985 + 0.015 * t, child: child),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: lift,
              builder: (context, child) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    // The shadow deepens as the card arrives, so it reads as
                    // rising towards the reader rather than simply appearing.
                    BoxShadow(
                      color: c.coralDeep
                          .withValues(alpha: 0.28 * (reduced ? 1 : lift.value)),
                      blurRadius: 34,
                      offset: Offset(0, 16 * (reduced ? 1 : lift.value)),
                    ),
                  ],
                ),
                child: child,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 28),
                decoration: BoxDecoration(
                  gradient: c.chip('coral'),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.t('You could receive every year',
                          'तुम्हाला दरवर्षी मिळू शकतात'),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.chipInkFaint),
                    ),
                    const SizedBox(height: 11),
                    // The count-up is decoration. Screen readers get the final
                    // figure straight, without being read a new number sixty
                    // times a second.
                    Semantics(
                      label: app.rupees(total),
                      excludeSemantics: true,
                      child: AnimatedBuilder(
                        animation: count,
                        builder: (context, _) => FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            app.rupees((total * count.value).round()),
                            maxLines: 1,
                            style: TextStyle(
                                fontFamily: AppText.display,
                                fontSize: 52,
                                height: 1,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.5,
                                color: c.chipInk),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      app.t('from ${app.cashSchemes.length} cash schemes',
                          '${app.digits('${app.cashSchemes.length}')} रोख योजनांमधून'),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.chipInkSoft),
                    ),
                  ],
                ),
              ),
            ),
            if (!reduced) _Sheen(t: sheen),
          ],
        ),
      ),
    );
  }
}

/// One pass of light across the card, like a page being tilted under a lamp.
///
/// This is the whole flourish. It is a narrow, low-opacity band that crosses
/// once and never returns — the difference between something feeling crafted
/// and something feeling like a slot machine is almost entirely restraint.
class _Sheen extends StatelessWidget {
  final Animation<double> t;
  const _Sheen({required this.t});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: t,
          builder: (context, _) {
            if (t.value <= 0 || t.value >= 1) return const SizedBox.shrink();
            // Travels from just off the left edge to just off the right.
            final x = -1.6 + 3.2 * t.value;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(x - 0.55, -1),
                  end: Alignment(x + 0.55, 1),
                  colors: const [
                    Color(0x00FFFFFF),
                    Color(0x24FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
