import 'dart:ui' show lerpDouble;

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
/// nothing bounces, nothing overshoots and there is no confetti. The tone to aim
/// for is a bank statement that happens to carry good news.
///
/// The screen never cuts to home. The figure counts up in the middle of an
/// empty screen, the schemes it is made of arrive underneath it, and then the
/// whole arrangement travels up into the position it occupies on the home
/// screen — one continuous movement, one curve, no transition. By the time the
/// route is swapped the two screens are already showing the same thing, so no
/// change is visible.
///
/// | ms | beat |
/// | --- | --- |
/// | 0 | three dots — "checking 214 schemes" |
/// | 1500 | the line, so the sentence is read before the money exists |
/// | 1900 | the count, quartic ease-out over 1150ms: it lands, it does not spin |
/// | 3150 | the qualifier, held still for 300ms — the pause makes it a moment |
/// | 3450 | the cards, 95ms apart, rising 30px |
/// | 4250 | the travel: 84sp → 48sp and up to the header slot |
/// | 5150 | home, arrived |
class RevealScreen extends StatefulWidget {
  /// Second launch onward: no stillness beat, a shorter count, 1.7s in total.
  /// The ceremony is for the first time somebody is told; after that it is a
  /// screen they are trying to get to.
  final bool reentry;
  const RevealScreen({super.key, this.reentry = false});
  @override
  State<RevealScreen> createState() => _RevealScreenState();
}

/// One timeline, read by every part of the screen, so the beats cannot drift
/// apart as the code changes.
class _Beats {
  final int check, lead, num_, sub, cards, morph, home, countMs;
  const _Beats({
    required this.check,
    required this.lead,
    required this.num_,
    required this.sub,
    required this.cards,
    required this.morph,
    required this.home,
    required this.countMs,
  });

  static const full = _Beats(
      check: 0,
      lead: 1500,
      num_: 1900,
      sub: 3150,
      cards: 3450,
      morph: 4250,
      home: 5150,
      countMs: 1150);

  static const reentry = _Beats(
      check: 0,
      lead: 0,
      num_: 120,
      sub: 760,
      cards: 820,
      morph: 1000,
      home: 1700,
      countMs: 560);

  Duration get total => Duration(milliseconds: home);

  /// A window on the shared controller, in milliseconds rather than fractions —
  /// the storyboard is written in milliseconds and translating it by hand at
  /// each site is how a beat quietly ends up 200ms out.
  Animation<double> span(Animation<double> parent, int from, int to,
          {Curve curve = Curves.easeOut}) =>
      CurvedAnimation(
        parent: parent,
        curve: Interval(from / home, (to / home).clamp(0, 1), curve: curve),
      );
}

/// Every positional move in the sequence rides this one curve, so the number
/// travelling and the cards rising read as a single gesture rather than as two
/// animations that happen to overlap.
const _travel = Cubic(0.2, 0.85, 0.2, 1);

class _RevealScreenState extends State<RevealScreen>
    with SingleTickerProviderStateMixin {
  late final _Beats _b = widget.reentry ? _Beats.reentry : _Beats.full;
  late final AnimationController _c =
      AnimationController(vsync: this, duration: _b.total);

  late final Animation<double> _count =
      _b.span(_c, _b.num_, _b.num_ + _b.countMs, curve: Curves.easeOutQuart);
  late final Animation<double> _leadIn = _b.span(_c, _b.lead, _b.lead + 450);
  late final Animation<double> _subIn = _b.span(_c, _b.sub, _b.sub + 300);
  late final Animation<double> _cardsIn = _b.span(_c, _b.cards, _b.cards + 600);
  late final Animation<double> _morph =
      _b.span(_c, _b.morph, _b.morph + 950, curve: _travel);
  late final Animation<double> _chrome =
      _b.span(_c, _b.morph + 250, _b.morph + 550);

  bool _left = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (Motion.reduced(context)) {
        // The settled frame is also the reduced-motion default. Somebody who
        // has asked the system to stop moving things gets the number, not a
        // shorter version of the show — and crucially not an automatic exit:
        // reduced motion means nothing moves, not that the moment is skipped.
        // They leave when they tap, like everybody else.
        _c.value = 1;
        return;
      }
      _c.forward().whenCompleteOrCancel(_leave);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Hands over to the real home screen. The swap is a plain cut on purpose:
  /// the last frame of this screen and the first frame of home are the same
  /// arrangement, so anything else would announce a change that did not happen.
  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => const HomeShell(),
    ));
  }

  /// A tap anywhere jumps to the settled state and goes on. No animation in
  /// this app is ever allowed to hold somebody up.
  void _skip() {
    _c.stop();
    _c.value = 1;
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final total = app.yearlyTotal;
        final mine = app.eligible;
        final zero = mine.isEmpty;

        return Scaffold(
          backgroundColor: c.screen,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: Stack(
              children: [
                // The one piece of decoration: a corner of gradient, the same
                // coral that will be on the first card.
                Positioned(
                  right: -90,
                  top: -40,
                  child: Opacity(
                    opacity: 0.22,
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                          gradient: c.chip('coral'), shape: BoxShape.circle),
                    ),
                  ),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, box) => AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) =>
                          _frame(context, box, total, mine, zero),
                    ),
                  ),
                ),
                // The checking beat, over everything, fading as the line
                // arrives. Only in the full sequence — on a re-entry there is
                // nothing to wait for.
                if (!widget.reentry)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _leadIn,
                        builder: (context, child) => Opacity(
                            opacity: (1 - _leadIn.value).clamp(0, 1),
                            child: child),
                        child: _Checking(count: app.schemes.length),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// One frame of the sequence.
  ///
  /// The hero is pushed down by a gap that shrinks to nothing rather than being
  /// positioned at hard-coded pixel tops: the storyboard's 250px and 62px are
  /// measured on a 412×892 frame, and a fixed number would put the figure off
  /// the bottom of a short screen and halfway up a tall one. The gap is a share
  /// of the height, so the movement is the same everywhere.
  Widget _frame(BuildContext context, BoxConstraints box, int total,
      List mine, bool zero) {
    final c = AppColors.of(context);
    final reduced = Motion.reduced(context);
    final m = _morph.value;
    final drop = lerpDouble(box.maxHeight * 0.26, 0, m)!;
    final size = lerpDouble(zero ? 64 : 84, 48, m)!;

    // Scrollable, because at 200% text scale on a 360x640 phone the caveat
    // alone is taller than the screen — and that combination is not an edge
    // case here, it is a description of a good share of the people this app is
    // written for. The drop is measured off the viewport outside this scroll
    // view, so the travel is the same distance on every screen.
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The header the figure is travelling towards. It fades in underneath
          // the movement, so the destination exists before the number lands.
          Opacity(
            opacity: _chrome.value,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 0),
              // Both sides shrink rather than push: at 200% text scale the
              // wordmark and a long profile name together are wider than a
              // 360dp phone, and a Spacer between two rigid children turns
              // that into an overflow instead of an ellipsis.
              child: Row(
                children: [
                  Expanded(
                    child: Text(app.t('MajhaLabh', 'माझा लाभ'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.serif(context, size: 20)),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: c.card,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(app.profileName(app.active),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: c.ink)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: drop),
          if (app.eligibleTotalIsUnverified)
            // Arrives with the number rather than after it. The moment holds;
            // only the claim softens. A caveat read after the figure has
            // already been believed is not a caveat.
            Opacity(
              opacity: _count.value > 0 || _c.value >= 1 ? 1 : 0,
              child: const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: HedgeStrip(),
              ),
            ),
          Opacity(
            opacity: _leadIn.value,
            child: Text(
                app.t('You may be entitled to', 'तुम्हाला मिळू शकतात'),
                style: AppText.label(context, size: 16)),
          ),
          const SizedBox(height: 6),
          // The count-up is decoration. Screen readers get the final figure
          // straight, without being read a new number sixty times a second.
          Semantics(
            label: app.rupees(total),
            excludeSemantics: true,
            child: Opacity(
              opacity: _count.value > 0 || _c.value >= 1 ? 1 : 0,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(app.rupees((total * _count.value).round()),
                    maxLines: 1, style: AppText.money(context, size: size)),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Opacity(
            opacity: _subIn.value,
            child: Text(
              zero
                  ? app.t('nothing matched this year — here is what could change that',
                      'यंदा जुळणारी योजना नाही — पुढे काय करता येईल ते पहा')
                  : app.t('this year · across ${mine.length} schemes',
                      'या वर्षी · ${app.digits('${mine.length}')} योजनांमधून'),
              style: AppText.bodyText(context, size: 16),
            ),
          ),
          Opacity(
            opacity: _chrome.value,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _BreakdownTiles(),
            ),
          ),
          const SizedBox(height: 16),
          zero
              ? Opacity(opacity: _cardsIn.value, child: const _ZeroNext())
              : _Cards(t: _cardsIn, schemes: mine, chrome: _chrome),
          // The way on, live from the first frame and never covered by the
          // animation. Under reduced motion it is the only way on, because
          // nothing auto-advances for someone who asked movement to stop.
          Opacity(
            opacity: reduced ? 1 : (1 - _chrome.value).clamp(0, 1),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 18, 0, 20),
              child: Column(
                children: [
                  if (!reduced && _c.value < 1) ...[
                    Text(
                      app.t('Tap anywhere to skip',
                          'सोडण्यासाठी स्क्रीनवर टॅप करा'),
                      textAlign: TextAlign.center,
                      style: AppText.micro(context),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: PillButton(
                      label: app.t('See my schemes', 'माझ्या योजना बघा'),
                      onTap: _skip,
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

/// The stillness beat. Long enough that the match feels done, short enough not
/// to annoy — and honest about what is happening, which is that nothing is
/// being sent anywhere.
class _Checking extends StatefulWidget {
  final int count;
  const _Checking({required this.count});
  @override
  State<_Checking> createState() => _CheckingState();
}

class _CheckingState extends State<_Checking>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ColoredBox(
      color: c.screen,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3.5),
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, child) {
                        // Each dot runs the same loop, a fifth of a cycle
                        // apart, so the row reads as one pulse travelling.
                        final p = (_c.value - i * 0.18) % 1.0;
                        final k = (1 - (p * 2 - 1).abs()).clamp(0.0, 1.0);
                        return Opacity(
                          opacity: 0.25 + 0.75 * k,
                          child: Transform.scale(scale: 0.85 + 0.15 * k, child: child),
                        );
                      },
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration:
                            BoxDecoration(color: c.ink, shape: BoxShape.circle),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              app.t('Checking ${widget.count} schemes…',
                  '${app.digits('${widget.count}')} योजना तपासत आहोत…'),
              style: AppText.bodyText(context, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              app.t('Every figure is worked out on your phone. Nothing leaves it.',
                  'सर्व हिशेब तुमच्या फोनवरच. काहीही बाहेर जात नाही.'),
              textAlign: TextAlign.center,
              style: AppText.micro(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// The schemes the total is made of, arriving one at a time so the figure
/// visibly decomposes into real things.
class _Cards extends StatelessWidget {
  final Animation<double> t, chrome;
  final List schemes;
  const _Cards({required this.t, required this.schemes, required this.chrome});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: chrome.value,
          child: SectionHead(app.t('Your schemes', 'तुमच्या योजना')),
        ),
        for (int i = 0; i < schemes.length; i++)
          Builder(builder: (context) {
            // 95ms apart, as the storyboard specifies, expressed as a slice of
            // the shared window so every card lands inside the same beat
            // however many there are.
            final start = (i * 0.16).clamp(0.0, 0.7);
            final k = ((t.value - start) / (1 - start)).clamp(0.0, 1.0);
            return Opacity(
              opacity: k,
              child: Transform.translate(
                offset: Offset(0, 30 * (1 - k)),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SchemeCard(
                    scheme: schemes[i],
                    showEligible: true,
                    onTap: () {},
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// The three kinds of money, as tiles. Compressed from the home card's rows
/// because at this point in the sequence they are arriving, not being read.
class _BreakdownTiles extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final rows = app.moneyBreakdown;
    const labels = [
      ('Recurring cash', 'नियमित रोख'),
      ('One-time grants', 'एकवेळ अनुदान'),
      ('Insurance cover', 'विमा कवच'),
    ];
    return Row(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(app.rupees(rows[i].$2),
                        maxLines: 1, style: AppText.money(context, size: 16)),
                  ),
                  const SizedBox(height: 1),
                  Text(app.t(labels[i].$1, labels[i].$2),
                      style: AppText.micro(context)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Zero matches. Not a failure state — a signpost.
///
/// A person who is told "nothing" and given nowhere to go closes the app and
/// does not come back, and the truth is that a zero here usually means a
/// missing document or an income band, not an absence of entitlement.
class _ZeroNext extends StatelessWidget {
  const _ZeroNext();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          app.t(
              'Nothing matched the answers you gave today. That does not mean you are not entitled — many benefits turn on a document or an income limit.',
              'तुमच्या आजच्या उत्तरांशी जुळणारी योजना आढळली नाही. याचा अर्थ तुम्ही पात्र नाही असा नाही — बरेच लाभ कागदपत्र किंवा उत्पन्न मर्यादेवर ठरतात.'),
          style: AppText.bodyText(context),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: c.chip('sage'),
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(app.t('One step from here', 'एक पाऊल पुढे'),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.chipInk)),
              const SizedBox(height: 3),
              Text(
                app.t('Tick the papers you already have — it often changes the answer.',
                    'तुमच्याकडे असलेली कागदपत्रं खूण करा — त्याने उत्तर बदलतं.'),
                style: TextStyle(
                    fontSize: 14, height: 1.4, color: c.chipInkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
