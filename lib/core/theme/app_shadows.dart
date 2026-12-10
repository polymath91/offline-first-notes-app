import 'package:flutter/widgets.dart';

/// Cards rely on borders and tint rather than heavy elevation.
abstract final class AppShadows {
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(color: Color(0x0A001C30), blurRadius: 18, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(color: Color(0x1F001C30), blurRadius: 24, offset: Offset(0, 10)),
  ];

  static const List<BoxShadow> none = <BoxShadow>[];
}
