import 'package:flutter/material.dart';

/// A small colored dot used for category and tag swatches.
class CategoryDot extends StatelessWidget {
  const CategoryDot({
    super.key,
    required this.color,
    this.size = 10,
    this.ring = false,
  });

  final Color color;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: ring
            ? Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: size * 0.18,
              )
            : null,
      ),
    );
  }
}
