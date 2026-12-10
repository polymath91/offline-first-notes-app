import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Row of filled/empty dots used by PIN entry.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    this.minimum = 4,
    this.maximum = 8,
    this.error = false,
  });

  final int length;
  final int minimum;
  final int maximum;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final int slots = length < minimum ? minimum : length;
    return Semantics(
      label: '$length of at least $minimum digits entered',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (int i = 0; i < slots; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < length
                    ? (error ? colors.danger : colors.primary)
                    : Colors.transparent,
                border: Border.all(
                  color: error ? colors.danger : colors.outline,
                  width: 1.6,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Numeric keypad with an optional biometric shortcut.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
    this.biometricEnabled = false,
    this.enabled = true,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;
  final bool biometricEnabled;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    Widget key({
      required Widget child,
      required VoidCallback? onTap,
      String? label,
    }) {
      return SizedBox(
        width: 72,
        height: 64,
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(999),
            child: Center(child: child),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final List<int> row in <List<int>>[
          <int>[1, 2, 3],
          <int>[4, 5, 6],
          <int>[7, 8, 9],
        ])
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (final int digit in row)
                key(
                  label: '$digit',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onDigit(digit);
                  },
                  child: Text(
                    '$digit',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (biometricEnabled && onBiometric != null)
              key(
                label: 'Use biometrics',
                onTap: onBiometric,
                child: Icon(Icons.fingerprint_rounded, color: colors.primary),
              )
            else
              const SizedBox(width: 72, height: 64),
            key(
              label: '0',
              onTap: () {
                HapticFeedback.selectionClick();
                onDigit(0);
              },
              child: Text(
                '0',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            key(
              label: 'Delete digit',
              onTap: onBackspace,
              child: Icon(
                Icons.backspace_outlined,
                color: colors.textSecondary,
                size: 22,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 3×3 pattern grid. The callback receives zero-based dots in drawing order.
class PatternPad extends StatefulWidget {
  const PatternPad({
    super.key,
    required this.onCompleted,
    this.error = false,
    this.enabled = true,
    this.size = 260,
  });

  final ValueChanged<List<int>> onCompleted;
  final bool error;
  final bool enabled;
  final double size;

  @override
  State<PatternPad> createState() => _PatternPadState();
}

class _PatternPadState extends State<PatternPad> {
  final List<int> _selected = <int>[];
  Offset? _pointer;

  static const List<Alignment> _alignments = <Alignment>[
    Alignment(-1, -1),
    Alignment(0, -1),
    Alignment(1, -1),
    Alignment(-1, 0),
    Alignment(0, 0),
    Alignment(1, 0),
    Alignment(-1, 1),
    Alignment(0, 1),
    Alignment(1, 1),
  ];

  Offset _centerFor(int index, Size size) {
    final Alignment alignment = _alignments[index];
    return Offset(
      size.width / 2 + alignment.x * size.width * 0.32,
      size.height / 2 + alignment.y * size.height * 0.32,
    );
  }

  int? _hitTest(Offset local, Size size) {
    for (int i = 0; i < 9; i++) {
      if ((_centerFor(i, size) - local).distance <= size.width * 0.13) {
        return i;
      }
    }
    return null;
  }

  void _addAt(Offset local, Size size) {
    if (!widget.enabled) {
      return;
    }
    final int? index = _hitTest(local, size);
    if (index == null || _selected.contains(index)) {
      setState(() => _pointer = local);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _selected.add(index);
      _pointer = local;
    });
  }

  void _finish() {
    if (_selected.isEmpty) {
      setState(() => _pointer = null);
      return;
    }
    final List<int> result = List<int>.from(_selected);
    setState(() {
      _selected.clear();
      _pointer = null;
    });
    widget.onCompleted(result);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (DragStartDetails details) =>
                _addAt(details.localPosition, size),
            onPanUpdate: (DragUpdateDetails details) =>
                _addAt(details.localPosition, size),
            onPanEnd: (_) => _finish(),
            onPanCancel: _finish,
            child: CustomPaint(
              painter: _PatternPainter(
                centers: <Offset>[
                  for (int i = 0; i < 9; i++) _centerFor(i, size),
                ],
                selected: _selected,
                pointer: _pointer,
                color: widget.error
                    ? context.colors.danger
                    : context.colors.primary,
                outline: context.colors.outline,
                surface: context.colors.card,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter({
    required this.centers,
    required this.selected,
    required this.pointer,
    required this.color,
    required this.outline,
    required this.surface,
  });

  final List<Offset> centers;
  final List<int> selected;
  final Offset? pointer;
  final Color color;
  final Color outline;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (selected.length >= 2) {
      final Path path = Path();
      for (int i = 0; i < selected.length; i++) {
        final Offset center = centers[selected[i]];
        if (i == 0) {
          path.moveTo(center.dx, center.dy);
        } else {
          path.lineTo(center.dx, center.dy);
        }
      }
      if (pointer != null) {
        path.lineTo(pointer!.dx, pointer!.dy);
      }
      canvas.drawPath(path, line);
    } else if (selected.length == 1 && pointer != null) {
      canvas.drawLine(centers[selected.first], pointer!, line);
    }

    for (int i = 0; i < centers.length; i++) {
      final bool active = selected.contains(i);
      canvas.drawCircle(
        centers[i],
        active ? 12 : 10,
        Paint()..color = active ? color : surface,
      );
      canvas.drawCircle(
        centers[i],
        active ? 12 : 10,
        Paint()
          ..color = active ? color : outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      if (active) {
        canvas.drawCircle(
          centers[i],
          4,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter oldDelegate) {
    return oldDelegate.selected != selected ||
        oldDelegate.pointer != pointer ||
        oldDelegate.color != color;
  }
}

/// Decorative lock illustration used on gate and management screens.
class LockEmblem extends StatelessWidget {
  const LockEmblem({super.key, this.size = 72, this.locked = true});

  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.accentTint,
        shape: BoxShape.circle,
        border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
      ),
      child: Transform.rotate(
        angle: locked ? 0 : math.pi / 24,
        child: Icon(
          locked ? Icons.lock_rounded : Icons.lock_open_rounded,
          color: colors.primary,
          size: size * 0.46,
        ),
      ),
    );
  }
}

/// Small inline error used by every verification surface.
class LockMessage extends StatelessWidget {
  const LockMessage({super.key, required this.message, this.isError = true});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return AnimatedSize(
      duration: const Duration(milliseconds: 160),
      child: message.trim().isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isError
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 16,
                    color: isError ? colors.danger : colors.success,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      message,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isError ? colors.danger : colors.success,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
