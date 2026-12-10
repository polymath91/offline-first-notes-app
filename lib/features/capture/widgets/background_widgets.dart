import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../catalog/catalog_models.dart';

/// Renders a note background recipe (gradient plus paper pattern).
class NoteBackgroundCanvas extends StatelessWidget {
  const NoteBackgroundCanvas({
    super.key,
    required this.background,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius,
  });

  final NoteBackground background;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: background.gradient),
        child: CustomPaint(
          painter: _PaperPatternPainter(
            pattern: background.pattern,
            color: _inkFor(background),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }

  static Color _inkFor(NoteBackground background) {
    final double luminance = background.startColor.computeLuminance();
    return luminance > 0.4 ? const Color(0x33001C30) : const Color(0x33FFFFFF);
  }
}

class NoteBackgroundPreview extends StatelessWidget {
  const NoteBackgroundPreview({
    super.key,
    required this.background,
    this.selected = false,
    this.onTap,
    this.label,
  });

  final NoteBackground background;
  final bool selected;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: NoteBackgroundCanvas(
            background: background,
            borderRadius: BorderRadius.zero,
            padding: const EdgeInsets.all(8),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                label ?? background.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.25,
                  color: _NoteBackgroundText.colorFor(background),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

abstract final class _NoteBackgroundText {
  static Color colorFor(NoteBackground background) {
    return background.startColor.computeLuminance() > 0.5
        ? const Color(0xFF001C30)
        : const Color(0xFFF8F6F4);
  }
}

class _PaperPatternPainter extends CustomPainter {
  const _PaperPatternPainter({required this.pattern, required this.color});

  final BackgroundPattern pattern;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (pattern == BackgroundPattern.none) {
      return;
    }
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    const double step = 28;
    switch (pattern) {
      case BackgroundPattern.none:
        return;
      case BackgroundPattern.dots:
        for (double x = step / 2; x < size.width; x += step) {
          for (double y = step / 2; y < size.height; y += step) {
            canvas.drawCircle(
              Offset(x, y),
              1.5,
              paint..style = PaintingStyle.fill,
            );
          }
        }
      case BackgroundPattern.grid:
        for (double x = step; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case BackgroundPattern.ruled:
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case BackgroundPattern.squares:
        for (double x = step; x < size.width; x += step * 2) {
          for (double y = step; y < size.height; y += step * 2) {
            canvas.drawRect(Rect.fromLTWH(x, y, step, step), paint);
          }
        }
      case BackgroundPattern.hearts:
        for (double x = step; x < size.width; x += step * 2) {
          for (double y = step; y < size.height; y += step * 2) {
            _heart(canvas, Offset(x, y), 5, paint..style = PaintingStyle.fill);
          }
        }
      case BackgroundPattern.stars:
        for (double x = step; x < size.width; x += step * 2) {
          for (double y = step; y < size.height; y += step * 2) {
            _star(canvas, Offset(x, y), 5, paint..style = PaintingStyle.fill);
          }
        }
      case BackgroundPattern.leaves:
        for (double x = step; x < size.width; x += step * 2) {
          for (double y = step; y < size.height; y += step * 2) {
            canvas.save();
            canvas.translate(x, y);
            canvas.rotate(math.pi / 4);
            canvas.drawOval(
              Rect.fromCenter(center: Offset.zero, width: 8, height: 4),
              paint..style = PaintingStyle.fill,
            );
            canvas.restore();
          }
        }
      case BackgroundPattern.confetti:
        for (double x = 8; x < size.width; x += step) {
          for (double y = 8; y < size.height; y += step) {
            canvas.drawCircle(
              Offset(x + (y % 7), y + (x % 5)),
              1.6,
              paint..style = PaintingStyle.fill,
            );
          }
        }
      case BackgroundPattern.waves:
        for (double y = step; y < size.height; y += step) {
          final Path path = Path()..moveTo(0, y);
          for (double x = 0; x < size.width; x += 36) {
            path.quadraticBezierTo(x + 18, y - 8, x + 36, y);
          }
          canvas.drawPath(path, paint);
        }
    }
  }

  void _heart(Canvas canvas, Offset center, double size, Paint paint) {
    final Path path = Path();
    path.moveTo(center.dx, center.dy + size);
    path.cubicTo(
      center.dx - size * 1.6,
      center.dy - size * 0.4,
      center.dx - size * 0.6,
      center.dy - size * 1.4,
      center.dx,
      center.dy - size * 0.5,
    );
    path.cubicTo(
      center.dx + size * 0.6,
      center.dy - size * 1.4,
      center.dx + size * 1.6,
      center.dy - size * 0.4,
      center.dx,
      center.dy + size,
    );
    canvas.drawPath(path, paint);
  }

  void _star(Canvas canvas, Offset center, double size, Paint paint) {
    final Path path = Path();
    for (int i = 0; i < 10; i++) {
      final double radius = i.isEven ? size : size * 0.45;
      final double angle = -math.pi / 2 + i * math.pi / 5;
      final Offset point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PaperPatternPainter oldDelegate) {
    return oldDelegate.pattern != pattern || oldDelegate.color != color;
  }
}
