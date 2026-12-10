import 'package:flutter/material.dart';

/// Clean-room catalog records for Phase 3 personalization.
///
/// Every record is generated from original color and shape data. No artwork is
/// copied from the source APK, and every item is free: there is deliberately no
/// `isVip`, price, crown, or entitlement field anywhere in this model.

@immutable
class NoteBackground {
  const NoteBackground({
    required this.id,
    required this.pack,
    required this.name,
    required this.startColor,
    required this.endColor,
    this.orientation = BackgroundOrientation.topBottom,
    this.pattern = BackgroundPattern.none,
    this.darkVariant = false,
  });

  final int id;
  final String pack;
  final String name;
  final Color startColor;
  final Color endColor;
  final BackgroundOrientation orientation;
  final BackgroundPattern pattern;
  final bool darkVariant;

  bool get isFree => true;

  LinearGradient get gradient => LinearGradient(
    begin: orientation.begin,
    end: orientation.end,
    colors: <Color>[startColor, endColor],
  );

  String get gradientKey =>
      '${_hex(startColor)}:${_hex(endColor)}:${orientation.name}:${pattern.name}';

  static String _hex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

enum BackgroundOrientation {
  topBottom(Alignment.topCenter, Alignment.bottomCenter),
  leftRight(Alignment.centerLeft, Alignment.centerRight),
  diagonal(Alignment.topLeft, Alignment.bottomRight),
  reverseDiagonal(Alignment.bottomLeft, Alignment.topRight);

  const BackgroundOrientation(this.begin, this.end);

  final Alignment begin;
  final Alignment end;
}

enum BackgroundPattern {
  none,
  dots,
  grid,
  ruled,
  squares,
  hearts,
  stars,
  leaves,
  confetti,
  waves,
}

@immutable
class DrawingBackground {
  const DrawingBackground({
    required this.id,
    required this.pack,
    required this.name,
    required this.style,
    required this.paper,
    required this.ink,
    this.landscape = false,
  });

  final int id;
  final String pack;
  final String name;
  final DrawingBackgroundStyle style;
  final Color paper;
  final Color ink;
  final bool landscape;

  bool get isFree => true;
}

enum DrawingBackgroundStyle {
  blank,
  grid,
  dotGrid,
  ruled,
  planner,
  checklist,
  storyboard,
  music,
  isometric,
  hexagon,
  diary,
  weekly,
}

@immutable
class PatternStamp {
  const PatternStamp({
    required this.id,
    required this.pack,
    required this.name,
    required this.icon,
    required this.color,
    this.alpha = 0.08,
  });

  final int id;
  final String pack;
  final String name;
  final IconData icon;
  final Color color;
  final double alpha;

  bool get isFree => true;
}

@immutable
class StickerItem {
  const StickerItem({
    required this.id,
    required this.pack,
    required this.name,
    required this.glyph,
  });

  final int id;
  final String pack;
  final String name;
  final String glyph;

  bool get isFree => true;
}

@immutable
class WashiTape {
  const WashiTape({
    required this.id,
    required this.pack,
    required this.name,
    required this.colors,
    required this.pattern,
  });

  final int id;
  final String pack;
  final String name;
  final List<Color> colors;
  final WashiPattern pattern;

  bool get isFree => true;
}

enum WashiPattern {
  solid,
  stripes,
  diagonal,
  dots,
  grid,
  scallop,
  checks,
  floral,
}

@immutable
class NoteFont {
  const NoteFont({
    required this.key,
    required this.label,
    required this.family,
    this.previewText = 'Handwritten note',
    this.weight = FontWeight.w400,
    this.style = FontStyle.normal,
    this.scale = 1,
    this.category = 'Open font',
  });

  final String key;
  final String label;

  /// A font family registered in `pubspec.yaml`, or a platform fallback such as
  /// `serif` and `monospace`.
  final String family;
  final String previewText;
  final FontWeight weight;
  final FontStyle style;

  /// Slight optical size adjustment for scripts that run large or small.
  final double scale;
  final String category;

  TextStyle styleFor(double size, {Color? color, double height = 1.4}) {
    return TextStyle(
      fontFamily: family,
      fontFamilyFallback: const <String>['Manrope', 'Roboto'],
      fontSize: size * scale,
      fontWeight: weight,
      fontStyle: style,
      color: color,
      height: height,
    );
  }

  bool get isFree => true;
}

@immutable
class NoteTemplate {
  const NoteTemplate({
    required this.key,
    required this.name,
    required this.category,
    required this.noteTitle,
    required this.contentDelta,
    required this.plainText,
    this.noteType = 'rich',
    this.styleJson = '{}',
  });

  final String key;
  final String name;
  final String category;
  final String noteTitle;
  final String contentDelta;
  final String plainText;
  final String noteType;
  final String styleJson;

  bool get isFree => true;
}

@immutable
class EmojiItem {
  const EmojiItem({
    required this.glyph,
    required this.name,
    required this.category,
    this.keywords = const <String>[],
  });

  final String glyph;
  final String name;
  final String category;
  final List<String> keywords;

  bool get isFree => true;
}
