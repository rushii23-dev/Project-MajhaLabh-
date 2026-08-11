import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'details_screen.dart';

/// The first thirty seconds, and now the first thing the app shows at all.
///
/// Nobody is asked to pick a language before they know what the app is — the
/// toggle sits in the corner, set to Marathi, and switching is one tap. A
/// choice offered is not a choice demanded.
///
/// The slides are full-bleed and cinematic: artwork edge to edge, a scrim, and
/// the words sitting on top of it. [_Slide.image] is the slot for real
/// photography or generated art — drop files into `assets/intro/`, uncomment
/// the assets block in `pubspec.yaml`, and name them here. Until then each
/// slide paints its own scene, so the screen is finished either way rather than
/// waiting on an art delivery.
///
/// **Over the scrim the text is light in both themes.** That is deliberate: a
/// dark scrim under bright type is how a photograph stays readable, and
/// inverting it in light mode would make every slide illegible.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _Slide {
  /// A bundled asset, or null to paint [scene] instead.
  ///
  /// Required rather than defaulted, so adding a slide is a decision about its
  /// artwork rather than an omission nobody notices.
  final String? image;
  final String scene;
  final String Function() headline;
  final String Function() body;
  final String chipColor;
  const _Slide({
    required this.image,
    required this.scene,
    required this.headline,
    required this.body,
    required this.chipColor,
  });
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _index = 0;

  // Concrete people with concrete situations — not "unlock your benefits".
  static final _slides = <_Slide>[
    _Slide(
      image: null, // assets/intro/farmer.jpg — see content/credits.md
      scene: 'farmer',
      headline: () => app.t('Ramesh farms two acres.', 'रमेश दोन एकर शेती करतो.'),
      body: () => app.t(
          'He was already owed ₹12,000 a year and did not know it. Answer a few '
              'questions and see what is yours.',
          'त्याला दरवर्षी ₹१२,००० मिळणार होते, पण माहीतच नव्हतं. काही प्रश्नांची '
              'उत्तरं द्या आणि तुमच्या हक्काचं बघा.'),
      chipColor: 'sage',
    ),
    _Slide(
      image: null, // assets/intro/homemaker.jpg — see content/credits.md
      scene: 'homemaker',
      headline: () => app.t('Sunita runs her home.', 'सुनीता घर सांभाळते.'),
      body: () => app.t(
          'Monthly support, free gas cylinders, a health card for the whole '
              'family — we show her which ones she can actually claim.',
          'दर महिना मदत, मोफत गॅस सिलिंडर, संपूर्ण कुटुंबासाठी आरोग्य कार्ड — '
              'यापैकी ती कशासाठी पात्र आहे ते आम्ही दाखवतो.'),
      chipColor: 'coral',
    ),
    _Slide(
      image: null, // assets/intro/student.jpg — see content/credits.md
      scene: 'student',
      headline: () => app.t('Pooja is in college.', 'पूजा महाविद्यालयात आहे.'),
      body: () => app.t(
          'Scholarships cover fees and living costs, but the forms close on '
              'dates nobody announces. We keep the papers and the steps in one place.',
          'शिष्यवृत्तीतून शुल्क व खर्च भागतो, पण अर्जाच्या तारखा कोणी सांगत नाही. '
              'कागदपत्रं आणि पायऱ्या आम्ही एकाच ठिकाणी ठेवतो.'),
      chipColor: 'blue',
    ),
    _Slide(
      image: null, // assets/intro/trust.jpg — see content/credits.md
      scene: 'trust',
      headline: () => app.t('Free, private, and not the government.',
          'मोफत, खाजगी, आणि सरकारी नाही.'),
      body: () => app.t(
          'Your answers stay on this phone — we never send them anywhere. '
              'MajhaLabh is an independent app that points you to the official '
              'government sites. Takes about 2 minutes.',
          'तुमची उत्तरं याच फोनवर राहतात — आम्ही ती कुठेही पाठवत नाही. MajhaLabh '
              'हे स्वतंत्र अ‍ॅप आहे, जे तुम्हाला अधिकृत सरकारी संकेतस्थळांकडे '
              'पाठवतं. साधारण २ मिनिटं लागतात.'),
      chipColor: 'sage',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _finish() {
    app.markIntroSeen();
    Navigator.of(context)
        .pushReplacement(Motion.route(const DetailsScreen()));
  }

  void _next() {
    if (_index == _slides.length - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
        duration: Motion.duration(context, Motion.normal),
        curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final last = _index == _slides.length - 1;
        return Scaffold(
          // Black rather than the cream page: the artwork runs to every edge,
          // so any gap during a swipe should read as the frame, not as a seam.
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) =>
                    _SlideView(slide: _slides[i], active: i == _index),
              ),

              // Skip sits here on every single slide — nobody gets trapped in a
              // tutorial, least of all someone who already knows the app.
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
                    // A Wrap, not a Row. At 200% system text "English" and
                    // "वगळा" together are wider than a 360dp phone, and the
                    // honest fix is to let Skip drop to its own line rather
                    // than to shrink the text of the two controls that have to
                    // stay readable. At ordinary sizes it lays out identically
                    // to the Row it replaced.
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      children: [
                        // Not const: a const widget instance is identical
                        // across rebuilds, so Flutter would skip it and the
                        // label would never follow a language change.
                        _LangPill(),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(kTapTarget, kTapTarget),
                            foregroundColor: Colors.white,
                          ),
                          child: Text(
                            app.t('Skip', 'वगळा'),
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white),
                          ),
                        ),
                      ],
                      ),
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Dots(count: _slides.length, index: _index),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: PillButton(
                            label: last
                                ? app.t('Get started', 'सुरू करा')
                                : app.t('Next', 'पुढे'),
                            onTap: _next,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Language, offered rather than demanded.
///
/// It names the language you would be switching *to*, not the one you are in —
/// one word instead of a two-word segmented control. That is the difference
/// between fitting and not fitting beside Skip on a 360dp screen at 200% text,
/// and it reads as an action rather than a setting, which is what it is.
///
/// Light-on-dark because it sits over the artwork; the app's own [LangToggle]
/// is themed for a cream page.
class _LangPill extends StatelessWidget {
  const _LangPill();

  @override
  Widget build(BuildContext context) {
    final toMarathi = app.lang != 'mr';
    final label = toMarathi ? 'मराठी' : 'English';

    return Semantics(
      button: true,
      label: app.t('Switch to Marathi', 'इंग्रजीमध्ये बदला'),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => app.setLang(toMarathi ? 'mr' : 'en'),
        behavior: HitTestBehavior.opaque,
        child: Container(
          // No `alignment` here: a Container given an alignment under loose
          // constraints grows to fill them, and this one would swallow the
          // whole top row. The Row inside centres its own content.
          constraints: const BoxConstraints(minHeight: kTapTarget),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  final bool active;
  const _SlideView({required this.slide, required this.active});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        _KenBurns(
          active: active,
          child: slide.image != null
              ? Image.asset(slide.image!, fit: BoxFit.cover)
              : CustomPaint(
                  painter: _ScenePainter(
                    scene: slide.scene,
                    sky: c.chip(slide.chipColor),
                    ink: c.chipOn(slide.chipColor),
                  ),
                ),
        ),

        // The scrim. Without it, a bright sky and white type cancel out.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.42, 1.0],
              colors: [
                Color(0x59000000),
                Color(0x40000000),
                Color(0xE6000000),
              ],
            ),
          ),
        ),

        SafeArea(
          child: Padding(
            // Top clears the skip row; bottom clears the dots and the button.
            padding: const EdgeInsets.fromLTRB(24, 62, 24, 150),
            child: Column(
              // Sits on the floor of the frame, and grows upward from there.
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Flexible + a scroll view, so a long body at 200% text scale
                // scrolls inside the slide instead of overflowing off it. The
                // trust slide is the one that proves this is needed.
                Flexible(
                  child: SingleChildScrollView(
                    child: Semantics(
                      image: true,
                      label: _sceneLabel(slide.scene),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slide.headline(),
                            style: const TextStyle(
                              fontFamily: AppText.display,
                              fontSize: 30,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            slide.body(),
                            style: const TextStyle(
                              fontSize: 17,
                              height: 1.5,
                              color: Color(0xE6FFFFFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _sceneLabel(String scene) => switch (scene) {
        'farmer' => app.t('A farmer in his field at sunrise',
            'सूर्योदयाला शेतात उभा असलेला शेतकरी'),
        'homemaker' =>
          app.t('A woman at the door of her home', 'घराच्या दारात उभी असलेली स्त्री'),
        'student' =>
          app.t('A student outside her college', 'महाविद्यालयाबाहेर उभी विद्यार्थिनी'),
        _ => app.t('A padlock, for answers kept on this phone',
            'फोनवरच राहणाऱ्या उत्तरांसाठी कुलूप'),
      };
}

/// The slow drift that makes a still picture feel filmed. Eight seconds for a
/// few percent of scale — if you can see it moving, it is too fast.
///
/// Only the visible slide animates, so swiping through does not leave three
/// controllers running behind the one being looked at.
class _KenBurns extends StatefulWidget {
  final Widget child;
  final bool active;
  const _KenBurns({required this.child, required this.active});
  @override
  State<_KenBurns> createState() => _KenBurnsState();
}

class _KenBurnsState extends State<_KenBurns>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 8));

  @override
  void didUpdateWidget(_KenBurns old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && !Motion.reduced(context)) {
      if (!_c.isAnimating) _c.forward(from: _c.value);
    } else {
      _c.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.scale(
          scale: 1 + 0.08 * t,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _Dots extends StatelessWidget {
  final int count, index;
  const _Dots({required this.count, required this.index});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: app.t('Slide ${index + 1} of $count',
          '${app.digits('$count')} पैकी स्लाइड ${app.digits('${index + 1}')}'),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < count; i++)
            AnimatedContainer(
              duration: Motion.duration(context, Motion.normal),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 7,
              width: i == index ? 22 : 7,
              decoration: BoxDecoration(
                color: i == index
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.38),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

/// A scene with depth: sky, a low sun, two ridges, and someone standing in it.
///
/// This is the stand-in until real artwork lands, and it is built to survive
/// being the shipped version — layered and composed rather than a sticker on a
/// circle, because a full-bleed slide has nowhere to hide.
class _ScenePainter extends CustomPainter {
  final String scene;
  final LinearGradient sky;
  final Color ink;
  _ScenePainter({required this.scene, required this.sky, required this.ink});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;

    // Sky, from the same palette gradient the scheme chips use.
    canvas.drawRect(rect, Paint()..shader = sky.createShader(rect));

    // A low sun, sitting just above the horizon.
    final horizon = h * 0.66;
    canvas.drawCircle(
      Offset(w * 0.72, horizon - h * 0.14),
      w * 0.16,
      Paint()..color = ink.withValues(alpha: 0.16),
    );

    // Two ridges, the far one lighter, so the ground has distance in it.
    void ridge(double top, double lift, double alpha) {
      final path = Path()
        ..moveTo(0, top)
        ..quadraticBezierTo(w * 0.3, top - lift, w * 0.58, top + lift * 0.25)
        ..quadraticBezierTo(w * 0.82, top + lift * 0.7, w, top - lift * 0.3)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, Paint()..color = ink.withValues(alpha: alpha));
    }

    ridge(horizon, h * 0.05, 0.14);
    ridge(horizon + h * 0.09, h * 0.03, 0.24);

    final figure = Paint()
      ..color = ink.withValues(alpha: 0.82)
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = ink.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.014
      ..isAntiAlias = true;

    // Someone standing on the near ridge, a little off centre.
    final ground = horizon + h * 0.14;
    final cx = w * 0.32;
    final unit = h * 0.055; // head radius; everything else is relative to it

    // The shoulders start slightly *above* the base of the head so the two
    // shapes merge into one silhouette. Leave a gap and it reads as a floating
    // ball, which is the difference between a figure and a snowman.
    void person({double shoulder = 2.2, double height = 4.2}) {
      canvas.drawCircle(Offset(cx, ground - unit * height), unit, figure);
      final top = ground - unit * (height - 0.55);
      final body = Path()
        ..moveTo(cx - unit * shoulder, ground)
        ..cubicTo(cx - unit * shoulder, top + unit * 0.6, cx - unit * 1.15, top,
            cx, top)
        ..cubicTo(cx + unit * 1.15, top, cx + unit * shoulder, top + unit * 0.6,
            cx + unit * shoulder, ground)
        ..close();
      canvas.drawPath(body, figure);
    }

    switch (scene) {
      case 'farmer':
        person();
        // The wide brim of a working hat, resting on the crown rather than
        // slicing through it: head centre is 4.2 units up, radius is 1.
        final hatY = ground - unit * 5.25;
        canvas.drawLine(
            Offset(cx - unit * 2.1, hatY), Offset(cx + unit * 2.1, hatY), stroke);
        canvas.drawArc(
            Rect.fromCircle(center: Offset(cx, hatY), radius: unit * 1.1),
            math.pi, math.pi, false, stroke);
        // Crop rows running to the horizon.
        for (int i = 1; i <= 5; i++) {
          final y = ground + (h - ground) * (i / 6);
          canvas.drawLine(
            Offset(w * (0.5 - i * 0.11), y),
            Offset(w * (0.5 + i * 0.11), y),
            Paint()
              ..color = ink.withValues(alpha: 0.16)
              ..strokeWidth = w * 0.006
              ..strokeCap = StrokeCap.round,
          );
        }
      case 'homemaker':
        // A bun, and the drape of a pallu across one shoulder.
        canvas.drawCircle(
            Offset(cx, ground - unit * 5.05), unit * 0.55, figure);
        person();
        canvas.drawLine(Offset(cx - unit * 1.3, ground - unit * 2.2),
            Offset(cx + unit * 1.9, ground), stroke);
        // A doorway behind her.
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(w * 0.6, ground - unit * 5.6, w * 0.2, unit * 5.6),
            topLeft: Radius.circular(w * 0.1),
            topRight: Radius.circular(w * 0.1),
          ),
          Paint()..color = ink.withValues(alpha: 0.2),
        );
      case 'student':
        person(shoulder: 2.0, height: 4.0);
        // A book held in front of her.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(cx, ground - unit * 1.5),
                width: unit * 2.8,
                height: unit * 1.9),
            Radius.circular(unit * 0.2),
          ),
          stroke,
        );
        canvas.drawLine(Offset(cx, ground - unit * 2.45),
            Offset(cx, ground - unit * 0.55), stroke);
      default:
        // A padlock, centred: your answers stay on this phone.
        final c0 = Offset(w * 0.5, h * 0.44);
        for (final r in [0.30, 0.22]) {
          canvas.drawCircle(c0, w * r,
              Paint()..color = ink.withValues(alpha: 0.10));
        }
        final body = Rect.fromCenter(
            center: c0.translate(0, unit * 0.9),
            width: unit * 3.6,
            height: unit * 2.8);
        canvas.drawRRect(
          RRect.fromRectAndRadius(body, Radius.circular(unit * 0.5)),
          figure,
        );
        canvas.drawArc(
          Rect.fromCenter(
              center: c0.translate(0, -unit * 0.6),
              width: unit * 2.2,
              height: unit * 2.6),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = ink.withValues(alpha: 0.82)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w * 0.022,
        );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.sky != sky || old.ink != ink;
}
