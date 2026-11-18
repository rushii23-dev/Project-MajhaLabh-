import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_shell.dart';

/// The moment a person finds out what they are owed.
///
/// One controller drives the whole sequence, so the beats cannot drift apart:
///
/// | ms | beat |
/// | --- | --- |
/// | 0 | a spinner — "checking 214 schemes" |
/// | 1500 | the badge pops in and a ring of colour bursts out behind it |
/// | 1700 | the figure counts up and lands, it does not spin |
/// | 2900 | the breakdown tiles rise in |
/// | 3200 | the schemes behind the figure, one by one |
///
/// The screen then stays put until the person taps "See my schemes" — the
/// number is the point, and it should not slide away before it has been read.
/// A tap anywhere jumps straight to the finished frame. Under reduced motion
/// the finished frame is all there is.
class RevealScreen extends StatefulWidget {
  /// Shorter sequence with no checking beat, for coming back to this screen.
  final bool reentry;
  const RevealScreen({super.key, this.reentry = false});
  @override
  State<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends State<RevealScreen>
    with SingleTickerProviderStateMixin {
  late final int _totalMs = widget.reentry ? 2200 : 4000;
  late final int _checkEnd = widget.reentry ? 0 : 1500;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: _totalMs));

  /// A window on the shared controller, written in milliseconds after the
  /// checking beat.
  Animation<double> _span(int from, int to, {Curve curve = Curves.easeOut}) {
    final a = (_checkEnd + from) / _totalMs;
    final b = ((_checkEnd + to) / _totalMs).clamp(0.0, 1.0);
    return CurvedAnimation(
        parent: _c, curve: Interval(a.clamp(0.0, 1.0), b, curve: curve));
  }

  late final Animation<double> _checking = CurvedAnimation(
      parent: _c,
      curve: Interval(0, (_checkEnd / _totalMs).clamp(0.001, 1.0)));
  late final Animation<double> _badge =
      _span(0, 520, curve: Curves.easeOutBack);
  late final Animation<double> _burst = _span(80, 1100, curve: Curves.easeOut);
  late final Animation<double> _lead = _span(150, 500);
  late final Animation<double> _count =
      _span(200, 1400, curve: Curves.easeOutQuart);
  late final Animation<double> _sub = _span(1250, 1600);
  late final Animation<double> _tiles =
      _span(1400, 2000, curve: Curves.easeOutCubic);
  late final Animation<double> _list = _span(1700, 2500);

  bool _left = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (Motion.reduced(context)) {
        _c.value = 1;
        return;
      }
      _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    _c.stop();
    // Coming back from the profile page, the way on is back where they were.
    if (widget.reentry) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(Motion.route(const HomeShell()));
  }

  /// A tap anywhere finishes the animation at once. No animation in this app
  /// is ever allowed to hold somebody up.
  void _skip() {
    if (_c.isAnimating || _c.value < 1) {
      _c.stop();
      _c.value = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final reduced = Motion.reduced(context);
        return Scaffold(
          backgroundColor: c.screen,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: Stack(
              children: [
                const Positioned.fill(child: _Backdrop()),
                SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                        child: AnimatedBuilder(
                          animation: _c,
                          builder: (context, _) => Column(
                            children: [
                              Expanded(
                                child: Stack(
                                  children: [
                                    Positioned.fill(child: _result(context)),
                                    if (!widget.reentry &&
                                        _checking.value < 1)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: Opacity(
                                            opacity: (1 - _lead.value)
                                                .clamp(0.0, 1.0),
                                            child: _Checking(
                                              t: _c.value,
                                              count: app.schemes.length,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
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
                                  label: app.t(
                                      'See my schemes', 'माझ्या योजना बघा'),
                                  onTap: _leave,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

  /// The finished arrangement, with every part faded and lifted by its own
  /// slice of the timeline. Scaled down as a whole if the screen is short,
  /// so it never needs to scroll.
  Widget _result(BuildContext context) {
    final c = AppColors.of(context);
    final total = app.yearlyTotal;
    final mine = app.eligible;
    final zero = mine.isEmpty;

    Widget rise(Animation<double> a, Widget child, {double dy = 18}) =>
        Opacity(
          opacity: a.value.clamp(0.0, 1.0),
          child: Transform.translate(
              offset: Offset(0, dy * (1 - a.value)), child: child),
        );

    return LayoutBuilder(
      builder: (context, box) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: box.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The badge, with the burst painted behind it.
                SizedBox(
                  width: 220,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      if (_burst.value > 0 && _burst.value < 1)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _BurstPainter(
                              t: _burst.value,
                              colors: [c.coralA, c.sageA, c.blueA, c.warn],
                            ),
                          ),
                        ),
                      Transform.scale(
                        scale: _badge.value.clamp(0.0, 1.2),
                        child: Opacity(
                          opacity: _badge.value.clamp(0.0, 1.0),
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: c.chip(zero ? 'blue' : 'sage'),
                              boxShadow: [
                                BoxShadow(
                                  color: (zero ? c.blueA : c.sageA)
                                      .withValues(alpha: 0.55),
                                  blurRadius: 30,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              zero
                                  ? Icons.search_rounded
                                  : Icons.currency_rupee_rounded,
                              size: 46,
                              color: c.chipInk,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                rise(
                  _lead,
                  Text(
                    app.t('You may be entitled to', 'तुम्हाला मिळू शकतात'),
                    textAlign: TextAlign.center,
                    style: AppText.label(context, size: 16),
                  ),
                ),
                const SizedBox(height: 6),
                Semantics(
                  label: app.rupees(total),
                  excludeSemantics: true,
                  child: Opacity(
                    opacity: _count.value > 0 || _c.value >= 1 ? 1 : 0,
                    child: Text(
                      app.rupees((total * _count.value).round()),
                      maxLines: 1,
                      style: AppText.money(context, size: 60),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                rise(
                  _sub,
                  Text(
                    zero
                        ? app.t('Nothing matched yet — here is what can change that',
                            'अजून काही जुळलं नाही — काय बदलता येईल ते पहा')
                        : app.t('per year · from ${mine.length} schemes',
                            'दरवर्षी · ${app.digits('${mine.length}')} योजनांमधून'),
                    textAlign: TextAlign.center,
                    style: AppText.bodyText(context, size: 16, color: c.ink2),
                  ),
                ),
                const SizedBox(height: 22),
                if (zero)
                  rise(_tiles, const _ZeroNext())
                else ...[
                  rise(_tiles, const _BreakdownTiles(), dy: 24),
                  const SizedBox(height: 14),
                  _SchemeList(t: _list, schemes: mine),
                  if (app.eligibleTotalIsUnverified)
                    rise(
                      _list,
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline,
                                size: 14, color: c.coralDeep),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                app.t(
                                    'Some amounts are not yet verified — confirm before you count on them.',
                                    'काही रकमा अद्याप पडताळलेल्या नाहीत — भरवसा ठेवण्याआधी तपासा.'),
                                textAlign: TextAlign.center,
                                style: AppText.micro(context,
                                    color: c.coralDeep),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A plain warm wash, so the screen feels like a moment rather than a form.
class _Backdrop extends StatelessWidget {
  const _Backdrop();
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFBF8F2), const Color(0xFFF4E6CC), c.screen],
          stops: const [0, 0.45, 1],
        ),
      ),
    );
  }
}

/// The checking beat: a turning arc and an honest sentence about what is
/// happening, which is that nothing is being sent anywhere. Driven by the
/// screen's own controller, so it stops when the sequence stops.
class _Checking extends StatelessWidget {
  final double t;
  final int count;
  const _Checking({required this.t, required this.count});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(
              painter: _ArcPainter(
                  angle: t * math.pi * 8, track: c.line2, arc: c.ink),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            app.t('Checking $count schemes…',
                '${app.digits('$count')} योजना तपासत आहोत…'),
            style: AppText.heading(context, size: 17),
          ),
          const SizedBox(height: 6),
          Text(
            app.t('Worked out on your phone. Nothing leaves it.',
                'सर्व हिशेब तुमच्या फोनवरच. काहीही बाहेर जात नाही.'),
            textAlign: TextAlign.center,
            style: AppText.label(context),
          ),
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double angle;
  final Color track, arc;
  const _ArcPainter(
      {required this.angle, required this.track, required this.arc});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect.deflate(3), 0, math.pi * 2, false,
        stroke..color = track);
    canvas.drawArc(
        rect.deflate(3), angle, math.pi * 0.6, false, stroke..color = arc);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.angle != angle;
}

/// One ring of colour flying out from behind the badge and fading — played
/// once, the instant the answer arrives.
class _BurstPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  const _BurstPainter({required this.t, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final fade = (1 - t).clamp(0.0, 1.0);

    // The ring.
    canvas.drawCircle(
      centre,
      48 + 70 * t,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * fade
        ..color = colors[1].withValues(alpha: 0.6 * fade),
    );

    // The dots.
    const n = 16;
    for (int i = 0; i < n; i++) {
      final a = i / n * math.pi * 2 + (i.isEven ? 0 : 0.2);
      final reach = (i.isEven ? 100 : 78) * Curves.easeOutCubic.transform(t);
      final p = centre + Offset(math.cos(a), math.sin(a)) * (40 + reach);
      canvas.drawCircle(
        p,
        (i.isEven ? 5.0 : 3.5) * (0.4 + 0.6 * fade),
        Paint()..color = colors[i % colors.length].withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// The three kinds of money, side by side.
class _BreakdownTiles extends StatelessWidget {
  const _BreakdownTiles();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final rows = app.moneyBreakdown;
    final dots = [c.coralA, c.sageA, c.blueA];
    return Row(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line),
              ),
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: dots[i], shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(breakdownLabel(rows[i].$1),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.micro(context)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(app.rupees(rows[i].$2),
                        maxLines: 1, style: AppText.money(context, size: 18)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The schemes the figure is made of, arriving one at a time so the total
/// visibly breaks down into real things. At most four, then a count.
class _SchemeList extends StatelessWidget {
  final Animation<double> t;
  final List<Scheme> schemes;
  const _SchemeList({required this.t, required this.schemes});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shown = schemes.take(4).toList();
    final more = schemes.length - shown.length;
    final rows = <(Scheme?, int?)>[
      for (final s in shown) (s, null),
      if (more > 0) (null, more),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++)
            Builder(builder: (context) {
              final start = (i * 0.18).clamp(0.0, 0.7);
              final k = ((t.value - start) / (1 - start)).clamp(0.0, 1.0);
              final (scheme, extra) = rows[i];
              return Opacity(
                opacity: k,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - k)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : Border(top: BorderSide(color: c.line)),
                    ),
                    child: scheme == null
                        ? Text(
                            app.t('+ $extra more on the next screen',
                                '+ आणखी ${app.digits('$extra')} पुढच्या स्क्रीनवर'),
                            style: AppText.label(context, size: 13),
                          )
                        : Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: c.good,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.check_rounded,
                                    size: 15, color: c.onGood),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(app.tr(scheme.short),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.heading(context, size: 15)),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                schemeValue(scheme) == null
                                    ? app.t('in kind', 'वस्तूरूप')
                                    : app.rupees(schemeValue(scheme)!),
                                style: AppText.money(context, size: 16),
                              ),
                            ],
                          ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Zero matches. Not a failure state — a signpost: a zero here usually means
/// a missing document or an income band, not an absence of entitlement.
class _ZeroNext extends StatelessWidget {
  const _ZeroNext();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      children: [
        Text(
          app.t(
              'That does not mean you are not entitled — many benefits turn on a document or an income limit.',
              'याचा अर्थ तुम्ही पात्र नाही असा नाही — बरेच लाभ कागदपत्र किंवा उत्पन्न मर्यादेवर ठरतात.'),
          textAlign: TextAlign.center,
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
                app.t(
                    'Tick the papers you already have — it often changes the answer.',
                    'तुमच्याकडे असलेली कागदपत्रं खूण करा — त्याने उत्तर बदलतं.'),
                style:
                    TextStyle(fontSize: 14, height: 1.4, color: c.chipInkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
