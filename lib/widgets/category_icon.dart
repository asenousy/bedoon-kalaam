import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/item.dart';

class CategoryIcon extends StatelessWidget {
  final ItemCategory category;
  final double size;
  final Color? color;

  const CategoryIcon({
    super.key,
    required this.category,
    required this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? const Color(0xFF211515);

    return Semantics(
      image: true,
      label: category.title,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: _CategoryIconPainter(category, resolvedColor),
        ),
      ),
    );
  }
}

class _CategoryIconPainter extends CustomPainter {
  final ItemCategory category;
  final Color color;

  const _CategoryIconPainter(this.category, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    switch (category) {
      case ItemCategory.movies:
        _paintMovieCamera(canvas, size);
      case ItemCategory.series:
        _paintTelevision(canvas, size);
    }
  }

  void _paintMovieCamera(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final solid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (final reel in [
      Offset(unit * 0.32, unit * 0.29),
      Offset(unit * 0.61, unit * 0.27),
    ]) {
      canvas.drawCircle(reel, unit * 0.17, fill);
      canvas.drawCircle(reel, unit * 0.17, stroke);
      canvas.drawCircle(reel, unit * 0.045, solid);
    }

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(unit * 0.14, unit * 0.44, unit * 0.60, unit * 0.34),
      Radius.circular(unit * 0.08),
    );
    canvas.drawRRect(body, fill);
    canvas.drawRRect(body, stroke);

    final lens = Path()
      ..moveTo(unit * 0.75, unit * 0.52)
      ..lineTo(unit * 0.91, unit * 0.43)
      ..lineTo(unit * 0.91, unit * 0.79)
      ..lineTo(unit * 0.75, unit * 0.70)
      ..close();
    canvas.drawPath(lens, fill);
    canvas.drawPath(lens, stroke);

    canvas.drawLine(
      Offset(unit * 0.44, unit * 0.80),
      Offset(unit * 0.32, unit * 0.93),
      stroke,
    );
    canvas.drawLine(
      Offset(unit * 0.44, unit * 0.80),
      Offset(unit * 0.57, unit * 0.93),
      stroke,
    );
  }

  void _paintTelevision(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    canvas.drawLine(
      Offset(unit * 0.50, unit * 0.24),
      Offset(unit * 0.33, unit * 0.08),
      stroke,
    );
    canvas.drawLine(
      Offset(unit * 0.50, unit * 0.24),
      Offset(unit * 0.67, unit * 0.08),
      stroke,
    );

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(unit * 0.08, unit * 0.23, unit * 0.84, unit * 0.60),
      Radius.circular(unit * 0.13),
    );
    canvas.drawRRect(body, fill);
    canvas.drawRRect(body, stroke);

    final screen = RRect.fromRectAndRadius(
      Rect.fromLTWH(unit * 0.19, unit * 0.34, unit * 0.51, unit * 0.38),
      Radius.circular(unit * 0.07),
    );
    canvas.drawRRect(screen, stroke);
    canvas.drawCircle(Offset(unit * 0.81, unit * 0.43), unit * 0.04, stroke);
    canvas.drawCircle(Offset(unit * 0.81, unit * 0.61), unit * 0.04, stroke);
    canvas.drawLine(
      Offset(unit * 0.28, unit * 0.84),
      Offset(unit * 0.24, unit * 0.92),
      stroke,
    );
    canvas.drawLine(
      Offset(unit * 0.72, unit * 0.84),
      Offset(unit * 0.76, unit * 0.92),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_CategoryIconPainter oldDelegate) {
    return category != oldDelegate.category || color != oldDelegate.color;
  }
}
