import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Illustrated placeholder used when a companion has no photo URLs.
///
/// It is drawn in code from the companion id and photo index, so it is stable,
/// needs no bundled binaries, and is clearly an abstract illustration rather
/// than a photo of a real person.
class PlaceholderPortrait extends StatelessWidget {
  const PlaceholderPortrait({super.key, required this.seed, this.index = 0});

  final String seed;
  final int index;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child:
          CustomPaint(painter: PortraitPainter(_hash('$seed#$index'), index)),
    );
  }
}

int _hash(String value) {
  var hash = 0x811C9DC5;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7FFFFFFF;
  }
  return hash;
}

const _palettes = <List<Color>>[
  [Color(0xFF0E6E67), Color(0xFF7FD1C4)],
  [Color(0xFF3B3A8C), Color(0xFFB9A4F0)],
  [Color(0xFF8A4B2E), Color(0xFFF2C38B)],
  [Color(0xFF8C2F5B), Color(0xFFF4A6B8)],
  [Color(0xFF1F4E79), Color(0xFF8EC5E8)],
  [Color(0xFF4B6B2A), Color(0xFFCFE59A)],
];

class PortraitPainter extends CustomPainter {
  PortraitPainter(this.seed, this.index);

  final int seed;
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final palette = _palettes[seed % _palettes.length];
    final rect = Offset.zero & size;

    final angle = (index % 3) * 0.5;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-1 + angle, -1),
          end: Alignment(1 - angle, 1),
          colors: [palette[0], palette[1]],
        ).createShader(rect),
    );

    final blob = Paint()..color = Colors.white.withValues(alpha: 0.12);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(size.width * random.nextDouble(),
            size.height * random.nextDouble() * 0.8),
        size.width * (0.18 + random.nextDouble() * 0.4),
        blob,
      );
    }

    final figure = Paint()..color = Colors.white.withValues(alpha: 0.30);
    final centerX = size.width * (0.42 + random.nextDouble() * 0.16);
    final headRadius = size.width * 0.16;
    final headCenter = Offset(centerX, size.height * 0.27);
    canvas.drawCircle(headCenter, headRadius, figure);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(centerX, headCenter.dy + headRadius * 1.25),
            width: headRadius * 0.9,
            height: headRadius * 0.9),
        Radius.circular(headRadius * 0.3),
      ),
      figure,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(centerX, size.height * 0.56),
          width: size.width * 0.78,
          height: size.height * 0.36),
      figure,
    );
  }

  @override
  bool shouldRepaint(PortraitPainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.index != index;
}
