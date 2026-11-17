import 'package:flutter/material.dart';

import 'theme.dart';

/// The MajhaLabh mark: a rupee sun rising over two field furrows.
///
/// Drawn rather than shipped as a PNG, so it is sharp at every size from the
/// 24px app-bar mark to the 140px welcome screen, costs no asset bytes, and can
/// be animated (see [MajhaLabhLogo.riseProgress]).
///
/// Everything is laid out in a 200×200 design space and scaled by `size / 200`,
/// so the proportions can never drift between call sites.
///
/// Two variants:
///   * the default **open mark** — sun, rays and two furrows, transparent
///     behind, for use on the app's sand or paper surfaces;
///   * [MajhaLabhLogo.tile] — the launcher icon: the same sun on a dark sky
///     with full-bleed hills, inside a rounded square.
class LogoPalette {
  const LogoPalette._();

  /// Sky behind the tile variant — the app's ink, warmed slightly.
  static const skyTop = Color(0xFF23201A);
  static const skyBottom = Color(0xFF121009);

  /// The sun, bottom to top.
  static const sunLow = Color(0xFFE8803F);
  static const sunMid = Color(0xFFF3B14F);
  static const sunHigh = Color(0xFFFBE7A8);

  /// Rays. Gold on the dark tile, burnt coral on a light surface, so the mark
  /// keeps its contrast either way.
  static const rayOnDark = Color(0xFFF3C04F);
  static const rayOnLight = Color(0xFFC9532F);

  /// The two furrows, far and near.
  static const fieldFar = Color(0xFF4E6B32);
  static const fieldNear = Color(0xFF6E8B3D);

  /// The ₹ sitting in the sun. The app's ink, so the glyph reads as type
  /// rather than as a second colour.
  static const glyph = Color(0xFF17150F);
}

class MajhaLabhLogo extends StatelessWidget {
  /// Width and height in logical pixels. The mark is always square.
  final double size;

  /// Draw the launcher-icon variant: dark sky, glow, full-bleed hills, rounded
  /// square. The default is the open mark, which has a transparent background.
  final bool tile;

  /// 0 → the sun sits on the horizon with the rays unlit; 1 → fully risen.
  ///
  /// The welcome screen animates this from 0 to 1 once on open. It is a plain
  /// value rather than an internal controller so the caller owns the timing and
  /// can honour reduced motion by simply passing 1.
  final double riseProgress;

  const MajhaLabhLogo(
    this.size, {
    super.key,
    this.tile = false,
    this.riseProgress = 1,
  });

  /// The launcher-icon variant, at [size].
  const MajhaLabhLogo.tile(this.size, {super.key, this.riseProgress = 1})
      : tile = true;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(
          tile: tile,
          rise: riseProgress.clamp(0.0, 1.0),
          textDirection: Directionality.of(context),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final bool tile;
  final double rise;
  final TextDirection textDirection;

  _LogoPainter({
    required this.tile,
    required this.rise,
    required this.textDirection,
  });

  /// Every coordinate below is written in the 200×200 design space.
  static const _design = 200.0;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / _design;
    canvas.save();
    canvas.scale(u);

    if (tile) {
      _paintTile(canvas);
    } else {
      _paintOpen(canvas);
    }

    canvas.restore();
  }

  // ---- the open mark ----

  void _paintOpen(Canvas canvas) {
    _rays(canvas, LogoPalette.rayOnLight);
    _sun(canvas);
    _glyph(canvas);
    _furrows(canvas);
  }

  // ---- the launcher tile ----

  void _paintTile(Canvas canvas) {
    const board = Rect.fromLTWH(0, 0, _design, _design);
    final squircle = RRect.fromRectAndRadius(board, const Radius.circular(46));
    canvas.save();
    canvas.clipRRect(squircle);

    canvas.drawRect(
      board,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [LogoPalette.skyTop, LogoPalette.skyBottom],
        ).createShader(board),
    );

    // A soft dawn glow behind the sun, so the mark has depth at 128px without
    // needing a drop shadow the launcher would clip.
    canvas.drawCircle(
      const Offset(100, 108),
      78,
      Paint()
        ..shader = RadialGradient(
          colors: [
            LogoPalette.rayOnDark.withValues(alpha: 0.55 * rise),
            LogoPalette.rayOnDark.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: const Offset(100, 108), radius: 78),
        ),
    );

    _rays(canvas, LogoPalette.rayOnDark);
    _sun(canvas);
    _glyph(canvas);
    _hills(canvas);

    canvas.restore();
  }

  // ---- parts ----

  /// Five rays, shortest at the sides. They grow out of the sun as [rise]
  /// advances, so the mark reads as a sunrise rather than a static badge.
  void _rays(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: rise)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Each ray is an inner point (near the sun) and an outer point.
    const spokes = <(Offset, Offset)>[
      (Offset(100, 38), Offset(100, 20)),
      (Offset(54, 51), Offset(44, 36)),
      (Offset(146, 51), Offset(156, 36)),
      (Offset(31, 88), Offset(14, 82)),
      (Offset(169, 88), Offset(186, 82)),
    ];

    for (final (inner, outer) in spokes) {
      canvas.drawLine(
        inner,
        Offset.lerp(inner, outer, rise)!,
        paint,
      );
    }
  }

  void _sun(Canvas canvas) {
    const center = Offset(100, 104);
    const radius = 46.0;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            LogoPalette.sunLow,
            LogoPalette.sunMid,
            LogoPalette.sunHigh,
          ],
          stops: [0, 0.55, 1],
        ).createShader(bounds),
    );
  }

  /// The ₹ in the middle of the sun, laid out with a [TextPainter] so it picks
  /// up the real glyph rather than an approximation drawn from paths.
  void _glyph(Canvas canvas) {
    final tp = TextPainter(
      text: const TextSpan(
        text: '₹',
        style: TextStyle(
          color: LogoPalette.glyph,
          fontSize: 60,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    // Centred on the sun, nudged down a hair: the ₹ has a tall bar and no
    // descender, so its optical centre sits above its box centre.
    tp.paint(canvas, Offset(100 - tp.width / 2, 104 - tp.height / 2 + 2));
  }

  /// Two furrows under the sun, for the open mark. Curved bands rather than
  /// straight rules, so they read as ploughed ground.
  void _furrows(Canvas canvas) {
    void band(double top, double thickness, Color color) {
      final path = Path()
        ..moveTo(18, top)
        ..cubicTo(60, top - 14, 140, top - 14, 182, top)
        ..lineTo(182, top + thickness)
        ..cubicTo(140, top + thickness - 14, 60, top + thickness - 14, 18,
            top + thickness)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    band(152, 12, LogoPalette.fieldFar);
    band(176, 12, LogoPalette.fieldNear);
  }

  /// Full-bleed hills for the tile. The sky rectangle first, to cut the bottom
  /// off the sun so it genuinely sits behind the horizon.
  void _hills(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 134, _design, 66),
      Paint()..color = LogoPalette.skyBottom,
    );

    final far = Path()
      ..moveTo(-4, 150)
      ..cubicTo(50, 132, 150, 132, 204, 150)
      ..lineTo(204, 200)
      ..lineTo(-4, 200)
      ..close();
    canvas.drawPath(far, Paint()..color = LogoPalette.fieldFar);

    final near = Path()
      ..moveTo(-4, 168)
      ..cubicTo(60, 150, 140, 150, 204, 168)
      ..lineTo(204, 200)
      ..lineTo(-4, 200)
      ..close();
    canvas.drawPath(near, Paint()..color = LogoPalette.fieldNear);
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.tile != tile ||
      old.rise != rise ||
      old.textDirection != textDirection;
}

/// The mark beside the name, for the welcome screen and the app bar.
///
/// The Devanagari line is not a translation of the Latin one — both are the
/// app's name, and a Marathi reader should meet it in their own script first.
class MajhaLabhWordmark extends StatelessWidget {
  final double markSize;

  /// Lay the name out under the mark instead of beside it.
  final bool stacked;

  /// Draw the mark alongside the name. Set false where a mark is already on
  /// screen — the welcome screen shows a large one of its own, and a second
  /// copy tucked under it reads as a mistake.
  final bool showMark;

  /// Override the type colour, for the mark on a dark or coloured surface.
  final Color? color;

  const MajhaLabhWordmark({
    super.key,
    this.markSize = 44,
    this.stacked = false,
    this.showMark = true,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ink = color ?? c.ink;
    final soft = (color ?? c.ink2).withValues(alpha: color != null ? 0.78 : 1);

    final words = Column(
      crossAxisAlignment:
          stacked ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'MajhaLabh',
          style: AppText.serif(context, size: markSize * 0.52, color: ink)
              .copyWith(fontWeight: FontWeight.w700, height: 1.05),
        ),
        Text(
          'माझा लाभ',
          style: AppText.heading(context, size: markSize * 0.33, color: soft)
              .copyWith(height: 1.2),
        ),
      ],
    );

    if (!showMark) return words;

    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MajhaLabhLogo(markSize),
          SizedBox(height: markSize * 0.26),
          words,
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MajhaLabhLogo(markSize),
        SizedBox(width: markSize * 0.28),
        words,
      ],
    );
  }
}
