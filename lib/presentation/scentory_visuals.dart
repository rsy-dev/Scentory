import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'scentory_theme.dart';

class ScentGlyph extends StatelessWidget {
  const ScentGlyph({required this.family, this.size = 44, super.key});

  final String family;
  final double size;

  @override
  Widget build(BuildContext context) {
    final kind = _kindFor(family);
    final (background, accent) = switch (kind) {
      _GlyphKind.citrus => (const Color(0xFFF4E5A5), const Color(0xFFB88A21)),
      _GlyphKind.floral => (const Color(0xFFE8DCEC), const Color(0xFF9A78A5)),
      _GlyphKind.wood => (const Color(0xFFDCE3D1), const Color(0xFF71835F)),
      _GlyphKind.green => (const Color(0xFFD8E8D6), const Color(0xFF5D8A63)),
      _GlyphKind.spice => (const Color(0xFFF2DDD1), const Color(0xFFC47E5C)),
      _GlyphKind.resin => (const Color(0xFFF0E2CA), const Color(0xFFAA7C45)),
      _GlyphKind.gourmand => (const Color(0xFFEEDDE2), const Color(0xFFB77E8D)),
      _GlyphKind.aromatic => (const Color(0xFFD7E8E5), const Color(0xFF5F8C84)),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * .31),
        ),
        child: CustomPaint(painter: _ScentGlyphPainter(kind, accent)),
      ),
    );
  }

  static _GlyphKind _kindFor(String family) {
    final value = family.toLowerCase();
    if (value.contains('시트러스') || value.contains('citrus')) {
      return _GlyphKind.citrus;
    }
    if (value.contains('플로럴') || value.contains('floral')) {
      return _GlyphKind.floral;
    }
    if (value.contains('우디') ||
        value.contains('woody') ||
        value.contains('wood')) {
      return _GlyphKind.wood;
    }
    if (value.contains('그린') || value.contains('green')) {
      return _GlyphKind.green;
    }
    if (value.contains('스파이시') || value.contains('spicy')) {
      return _GlyphKind.spice;
    }
    if (value.contains('레진') || value.contains('resin')) {
      return _GlyphKind.resin;
    }
    if (value.contains('구르망') || value.contains('gourmand')) {
      return _GlyphKind.gourmand;
    }
    return _GlyphKind.aromatic;
  }
}

enum _GlyphKind {
  citrus,
  floral,
  wood,
  green,
  spice,
  resin,
  gourmand,
  aromatic,
}

class _ScentGlyphPainter extends CustomPainter {
  const _ScentGlyphPainter(this.kind, this.accent);

  final _GlyphKind kind;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final scale = size.width / 44;
    final fill = Paint()..color = accent;
    final line = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6 * scale;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    switch (kind) {
      case _GlyphKind.citrus:
        canvas.drawCircle(Offset.zero, 12, line);
        canvas.drawCircle(Offset.zero, 2.5, fill);
        for (var i = 0; i < 8; i++) {
          canvas.save();
          canvas.rotate(i * math.pi / 4);
          canvas.drawLine(const Offset(0, -4), const Offset(0, -11), line);
          canvas.restore();
        }
      case _GlyphKind.floral:
        for (var i = 0; i < 6; i++) {
          canvas.save();
          canvas.rotate(i * math.pi / 3);
          canvas.drawOval(const Rect.fromLTRB(-4.5, -13, 4.5, 1.5), fill);
          canvas.restore();
        }
        canvas.drawCircle(Offset.zero, 3.3, Paint()..color = scentoryWarmWhite);
      case _GlyphKind.wood:
        for (var i = 0; i < 3; i++) {
          final path = Path()
            ..moveTo(-12, -7 + i * 7)
            ..cubicTo(-5, -12 + i * 7, 4, -2 + i * 7, 12, -7 + i * 7);
          canvas.drawPath(path, line);
        }
      case _GlyphKind.green:
        final leaf = Path()
          ..moveTo(-12, 8)
          ..cubicTo(-13, -8, 2, -15, 12, -12)
          ..cubicTo(11, 1, 2, 12, -12, 8)
          ..close();
        canvas.drawPath(leaf, fill);
        canvas.drawLine(const Offset(-10, 7), const Offset(9, -10), line);
        canvas.drawLine(const Offset(-2, 0), const Offset(-3, -7), line);
        canvas.drawLine(const Offset(3, -5), const Offset(9, -5), line);
      case _GlyphKind.spice:
        for (var i = 0; i < 8; i++) {
          canvas.save();
          canvas.rotate(i * math.pi / 4);
          canvas.drawLine(const Offset(0, -4), const Offset(0, -12), line);
          canvas.drawCircle(const Offset(0, -13), 1.6, fill);
          canvas.restore();
        }
        canvas.drawCircle(Offset.zero, 3.5, fill);
      case _GlyphKind.resin:
        canvas.drawCircle(Offset.zero, 10, line);
        canvas.drawCircle(Offset.zero, 5, line);
        canvas.drawCircle(Offset.zero, 1.8, fill);
      case _GlyphKind.gourmand:
        final drop = Path()
          ..moveTo(0, -13)
          ..cubicTo(8, -4, 12, 0, 12, 6)
          ..cubicTo(12, 14, -12, 14, -12, 6)
          ..cubicTo(-12, 0, -8, -4, 0, -13)
          ..close();
        canvas.drawPath(drop, fill);
        canvas.drawArc(
          const Rect.fromLTRB(-6, 0, 6, 9),
          math.pi * .15,
          math.pi * .7,
          false,
          Paint()
            ..color = scentoryWarmWhite
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      case _GlyphKind.aromatic:
        for (var i = -1; i <= 1; i++) {
          canvas.save();
          canvas.rotate(i * .45);
          canvas.drawOval(const Rect.fromLTRB(-4, -12, 4, 5), fill);
          canvas.restore();
        }
        canvas.drawLine(const Offset(0, -5), const Offset(0, 12), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScentGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.accent != accent;
}

class BottleArtwork extends StatelessWidget {
  const BottleArtwork({
    this.token,
    this.width = 84,
    this.height = 120,
    super.key,
  });

  final String? token;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = switch (token) {
      'rose' => const Color(0xFFD7A5B0),
      'amber' => const Color(0xFFD4C48D),
      'leaf' => const Color(0xFFB9CBAE),
      'blue' => const Color(0xFFA7C5BC),
      'violet' => const Color(0xFFC7B8CC),
      _ => const Color(0xFFD4C995),
    };
    return Semantics(
      image: true,
      label: 'Decorative saved blend bottle',
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: height,
          child: CustomPaint(painter: _BottlePainter(color)),
        ),
      ),
    );
  }
}

class _BottlePainter extends CustomPainter {
  const _BottlePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final scale = size.width / 84;
    canvas.save();
    canvas.scale(scale, size.height / 120);
    final orbit = Paint()
      ..color = Colors.white.withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, 60), width: 76, height: 88),
      orbit,
    );
    canvas.drawCircle(Offset(67, 32), 2.2, Paint()..color = scentoryCoral);
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 25, 27, 50, 75),
      const Radius.circular(13),
    );
    canvas.drawRRect(
      body.shift(const Offset(0, 3)),
      Paint()..color = scentoryInk.withValues(alpha: .12),
    );
    canvas.drawRRect(body, Paint()..color = color);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 17, 34, 34, 59),
        const Radius.circular(8),
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: .32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 9, 17, 18, 13),
        const Radius.circular(4),
      ),
      Paint()..color = scentoryInk,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BottlePainter oldDelegate) =>
      oldDelegate.color != color;
}
