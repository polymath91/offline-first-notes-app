import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../catalog/catalog_models.dart';
import '../data/drawing_models.dart';

/// Paints both the paper and every committed drawing primitive.
class DrawingPainter extends CustomPainter {
  DrawingPainter(this.document, {this.preview});

  final DrawingDocument document;
  final DrawingElement? preview;

  @override
  void paint(Canvas canvas, Size size) {
    final DrawingBackground background = document.background;
    final Rect bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = background.paper);
    paintDrawingBackground(canvas, size, background);
    for (final DrawingElement element in document.elements) {
      _paintElement(canvas, element, background);
    }
    if (preview != null) {
      _paintElement(canvas, preview!, background);
    }
  }

  void _paintElement(
    Canvas canvas,
    DrawingElement element,
    DrawingBackground background,
  ) {
    switch (element.kind) {
      case DrawingElementKind.stroke:
        _paintStroke(canvas, element);
        break;
      case DrawingElementKind.pattern:
        _paintIcon(canvas, element);
        break;
      case DrawingElementKind.sticker:
        _paintGlyph(canvas, element);
        break;
      case DrawingElementKind.tape:
        _paintTape(canvas, element);
        break;
      case DrawingElementKind.text:
        _paintText(canvas, element);
        break;
    }
  }

  void _paintStroke(Canvas canvas, DrawingElement element) {
    if (element.points.length < 2) {
      if (element.points.length == 1) {
        canvas.drawCircle(
          element.points.first,
          element.width / 2,
          Paint()..color = element.color.withValues(alpha: element.opacity),
        );
      }
      return;
    }
    final Path path = Path()
      ..moveTo(element.points.first.dx, element.points.first.dy);
    for (int i = 1; i < element.points.length - 1; i++) {
      final Offset current = element.points[i];
      final Offset next = element.points[i + 1];
      final Offset mid = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    final Offset last = element.points.last;
    path.lineTo(last.dx, last.dy);
    final double multiplier = switch (element.brush) {
      DrawingBrush.pen => 1,
      DrawingBrush.marker => 1.8,
      DrawingBrush.highlighter => 3.4,
      DrawingBrush.eraser => 4,
    };
    final double alpha = switch (element.brush) {
      DrawingBrush.pen => element.opacity,
      DrawingBrush.marker => math.min(0.75, element.opacity),
      DrawingBrush.highlighter => 0.28,
      DrawingBrush.eraser => 1,
    };
    final Paint paint = Paint()
      ..color = element.color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = element.width * multiplier;
    canvas.drawPath(path, paint);
  }

  void _paintIcon(Canvas canvas, DrawingElement element) {
    if (element.iconCodePoint == null) {
      return;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(element.iconCodePoint!),
        style: TextStyle(
          fontFamily: 'MaterialIcons',
          fontSize: element.size,
          color: element.color.withValues(alpha: element.opacity),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(element.position.dx, element.position.dy);
    canvas.rotate(element.rotation);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  void _paintGlyph(Canvas canvas, DrawingElement element) {
    final String? glyph = element.glyph;
    if (glyph == null) {
      return;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(fontSize: element.size, color: element.color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(element.position.dx, element.position.dy);
    canvas.rotate(element.rotation);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  void _paintTape(Canvas canvas, DrawingElement element) {
    final Rect rect =
        element.rect ??
        Rect.fromCenter(
          center: element.position,
          width: element.size * 2,
          height: element.size * 0.55,
        );
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(element.rotation);
    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      ),
      const Radius.circular(3),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      ),
      Paint()..color = element.color.withValues(alpha: 0.88),
    );
    final Paint ink = Paint()
      ..color = (element.secondaryColor ?? Colors.white).withValues(alpha: 0.7)
      ..strokeWidth = 2;
    switch (element.pattern) {
      case DrawingElementPattern.solid:
        break;
      case DrawingElementPattern.stripes:
        for (double x = -rect.width; x < rect.width; x += 12) {
          canvas.drawLine(Offset(x, -rect.height), Offset(x, rect.height), ink);
        }
        break;
      case DrawingElementPattern.diagonal:
        for (double x = -rect.width; x < rect.width; x += 14) {
          canvas.drawLine(
            Offset(x, -rect.height),
            Offset(x + rect.height, rect.height),
            ink,
          );
        }
        break;
      case DrawingElementPattern.dots:
        for (double x = -rect.width; x < rect.width; x += 14) {
          for (double y = -rect.height; y < rect.height; y += 10) {
            canvas.drawCircle(Offset(x, y), 1.8, ink);
          }
        }
        break;
      case DrawingElementPattern.grid:
        for (double x = -rect.width; x < rect.width; x += 14) {
          canvas.drawLine(Offset(x, -rect.height), Offset(x, rect.height), ink);
        }
        for (double y = -rect.height; y < rect.height; y += 12) {
          canvas.drawLine(Offset(-rect.width, y), Offset(rect.width, y), ink);
        }
        break;
      case DrawingElementPattern.scallop:
        for (double x = -rect.width; x < rect.width; x += 14) {
          canvas.drawCircle(Offset(x, -rect.height / 2), 4, ink);
          canvas.drawCircle(Offset(x, rect.height / 2), 4, ink);
        }
        break;
      case DrawingElementPattern.checks:
        for (double x = -rect.width; x < rect.width; x += 16) {
          for (double y = -rect.height; y < rect.height; y += 16) {
            canvas.drawRect(
              Rect.fromLTWH(x, y, 8, 8),
              ink..style = PaintingStyle.fill,
            );
          }
        }
        break;
      case DrawingElementPattern.floral:
        for (double x = -rect.width; x < rect.width; x += 20) {
          canvas.drawCircle(Offset(x, 0), 3, ink);
          canvas.drawCircle(Offset(x + 6, 5), 2, ink);
        }
        break;
    }
    canvas.restore();
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.08),
    );
    canvas.restore();
  }

  void _paintText(Canvas canvas, DrawingElement element) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: element.text ?? '',
        style: TextStyle(
          color: element.color,
          fontSize: element.size,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 360);
    canvas.save();
    canvas.translate(element.position.dx, element.position.dy);
    canvas.rotate(element.rotation);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) {
    return oldDelegate.document != document || oldDelegate.preview != preview;
  }
}

/// Draws one of the generated paper styles behind strokes.
void paintDrawingBackground(
  Canvas canvas,
  Size size,
  DrawingBackground background,
) {
  final Paint grid = Paint()
    ..color = background.ink.withValues(alpha: 0.35)
    ..strokeWidth = 1;
  final double step = 42;
  switch (background.style) {
    case DrawingBackgroundStyle.blank:
      return;
    case DrawingBackgroundStyle.grid:
      for (double x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      }
      for (double y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
    case DrawingBackgroundStyle.dotGrid:
      final Paint dot = Paint()..color = background.ink.withValues(alpha: 0.45);
      for (double x = step / 2; x < size.width; x += step / 2) {
        for (double y = step / 2; y < size.height; y += step / 2) {
          canvas.drawCircle(Offset(x, y), 1.9, dot);
        }
      }
    case DrawingBackgroundStyle.ruled:
      for (double y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
      canvas.drawLine(
        Offset(step * 1.6, 0),
        Offset(step * 1.6, size.height),
        Paint()
          ..color = const Color(0xFFFF8A80).withValues(alpha: 0.45)
          ..strokeWidth = 1.4,
      );
    case DrawingBackgroundStyle.planner:
      final double column = size.width / 2;
      canvas.drawLine(Offset(column, 0), Offset(column, size.height), grid);
      for (double y = step * 1.5; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
      for (double y = step / 4; y < size.height; y += step / 2) {
        canvas.drawCircle(Offset(step / 3, y), 2, grid);
      }
    case DrawingBackgroundStyle.checklist:
      for (double y = step; y < size.height; y += step * 1.25) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(step / 2, y - 9, 18, 18),
            const Radius.circular(3),
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = background.ink
            ..strokeWidth = 1,
        );
        canvas.drawLine(
          Offset(step * 1.4, y),
          Offset(size.width - step, y),
          grid,
        );
      }
    case DrawingBackgroundStyle.storyboard:
      final double w = (size.width - step * 3) / 2;
      final double h = (size.height - step * 3) / 2;
      for (int i = 0; i < 2; i++) {
        for (int j = 0; j < 2; j++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(step + i * (w + step), step + j * (h + step), w, h),
              const Radius.circular(10),
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = background.ink
              ..strokeWidth = 1,
          );
        }
      }
    case DrawingBackgroundStyle.music:
      for (double y = step; y < size.height; y += step) {
        for (int line = 0; line < 5; line++) {
          canvas.drawLine(
            Offset(0, y + line * 9),
            Offset(size.width, y + line * 9),
            grid,
          );
        }
      }
    case DrawingBackgroundStyle.isometric:
      const double s = 32;
      for (double y = 0; y < size.height; y += s * 0.86) {
        final double offset = ((y / (s * 0.86)).round() % 2) * (s / 2);
        for (double x = -s; x < size.width + s; x += s) {
          canvas.drawLine(
            Offset(x + offset, y),
            Offset(x + offset + s / 2, y + s * 0.86),
            grid,
          );
          canvas.drawLine(
            Offset(x + offset + s / 2, y + s * 0.86),
            Offset(x + offset + s, y),
            grid,
          );
        }
      }
    case DrawingBackgroundStyle.hexagon:
      final Paint hex = Paint()
        ..style = PaintingStyle.stroke
        ..color = background.ink.withValues(alpha: 0.3)
        ..strokeWidth = 1;
      const double radius = 28;
      for (double y = 0; y < size.height + radius; y += radius * 1.5) {
        for (double x = 0; x < size.width + radius; x += radius * 1.75) {
          final Path path = Path();
          for (int i = 0; i < 6; i++) {
            final double angle = (math.pi / 3) * i;
            final Offset point = Offset(
              x + radius * math.cos(angle),
              y + radius * math.sin(angle),
            );
            if (i == 0) {
              path.moveTo(point.dx, point.dy);
            } else {
              path.lineTo(point.dx, point.dy);
            }
          }
          path.close();
          canvas.drawPath(path, hex);
        }
      }
    case DrawingBackgroundStyle.diary:
      for (double y = step * 1.2; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
      final Paint margin = Paint()
        ..color = const Color(0xFFFF8A80).withValues(alpha: 0.35)
        ..strokeWidth = 1.4;
      canvas.drawLine(
        Offset(step * 1.2, 0),
        Offset(step * 1.2, size.height),
        margin,
      );
      canvas.drawLine(
        Offset(0, step),
        Offset(size.width, step),
        Paint()
          ..color = background.ink
          ..strokeWidth = 2,
      );
    case DrawingBackgroundStyle.weekly:
      final double col = (size.width - step) / 7;
      for (int i = 0; i <= 7; i++) {
        canvas.drawLine(
          Offset(i * col + step / 2, step * 1.6),
          Offset(i * col + step / 2, size.height),
          grid,
        );
      }
      canvas.drawLine(
        Offset(0, step * 1.6),
        Offset(size.width, step * 1.6),
        Paint()
          ..color = background.ink
          ..strokeWidth = 1.5,
      );
      for (double y = step * 2.6; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
  }
}
