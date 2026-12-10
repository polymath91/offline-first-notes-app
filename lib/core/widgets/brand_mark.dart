import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Original brand mark: a folded paper note with a soft blue leaf.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Semantics(
      label: 'MyNotes',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _BrandMarkPainter(
          paper: colors.card,
          ink: colors.ink,
          primary: colors.primary,
          tint: colors.primaryContainer,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    required this.paper,
    required this.ink,
    required this.primary,
    required this.tint,
  });

  final Color paper;
  final Color ink;
  final Color primary;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final double unit = size.width;
    final Rect body = Rect.fromLTWH(
      unit * 0.08,
      unit * 0.10,
      unit * 0.80,
      unit * 0.80,
    );
    final RRect rounded = RRect.fromRectAndRadius(
      body,
      Radius.circular(unit * 0.20),
    );
    final Paint fill = Paint()..color = paper;
    final Paint stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.045;

    canvas.drawRRect(rounded, fill);
    canvas.drawRRect(rounded, stroke);

    final Path fold = Path()
      ..moveTo(body.right - unit * 0.24, body.top)
      ..lineTo(body.right, body.top + unit * 0.24)
      ..lineTo(body.right - unit * 0.24, body.top + unit * 0.24)
      ..close();
    canvas.drawPath(fold, Paint()..color = tint);
    canvas.drawPath(fold, stroke);

    final Paint line = Paint()
      ..color = ink.withValues(alpha: 0.24)
      ..strokeWidth = unit * 0.035
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final double y = body.top + unit * (0.42 + i * 0.15);
      final double right = body.right - unit * (i == 2 ? 0.32 : 0.16);
      canvas.drawLine(
        Offset(body.left + unit * 0.16, y),
        Offset(right, y),
        line,
      );
    }

    final Path leaf = Path()
      ..moveTo(unit * 0.56, unit * 0.30)
      ..quadraticBezierTo(unit * 0.80, unit * 0.26, unit * 0.86, unit * 0.48)
      ..quadraticBezierTo(unit * 0.66, unit * 0.56, unit * 0.56, unit * 0.30)
      ..close();
    canvas.drawPath(leaf, Paint()..color = primary.withValues(alpha: 0.92));
    final Path vein = Path()
      ..moveTo(unit * 0.58, unit * 0.32)
      ..quadraticBezierTo(unit * 0.70, unit * 0.40, unit * 0.80, unit * 0.47);
    canvas.drawPath(
      vein,
      Paint()
        ..color = paper.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.022
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) {
    return oldDelegate.paper != paper ||
        oldDelegate.ink != ink ||
        oldDelegate.primary != primary ||
        oldDelegate.tint != tint;
  }
}

/// Mark plus wordmark, used on splash, drawer header, and About.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.markSize = 40,
    this.showTagline = false,
    this.vertical = false,
  });

  final double markSize;
  final bool showTagline;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Widget text = Column(
      crossAxisAlignment: vertical
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'MyNotes',
          style: AppTypography.wordmark(
            colors.textPrimary,
          ).copyWith(fontSize: markSize * 0.62, height: 1.05),
        ),
        if (showTagline)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'A quiet place for what matters',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
            ),
          ),
      ],
    );

    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BrandMark(size: markSize * 1.5),
          const SizedBox(height: 16),
          text,
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        BrandMark(size: markSize),
        const SizedBox(width: 12),
        Flexible(child: text),
      ],
    );
  }
}
