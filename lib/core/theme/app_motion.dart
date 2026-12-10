import 'package:flutter/animation.dart';

/// Motion tokens from CLONE_PLAN.md §3.5.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration page = Duration(milliseconds: 300);
  static const Duration splash = Duration(milliseconds: 1500);
  static const Duration settle = Duration(milliseconds: 900);

  static const Curve fastCurve = Curves.easeOutCubic;
  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve pageCurve = Curves.easeInOutCubic;
}
