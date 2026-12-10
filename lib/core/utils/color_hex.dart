import 'package:flutter/material.dart';

/// Parses `#RRGGBB` and `#AARRGGBB` color strings used by the note schema.
Color colorFromHex(String hex, {Color fallback = const Color(0xFF149EFE)}) {
  String value = hex.trim().replaceFirst('#', '');
  if (value.length == 6) {
    value = 'FF$value';
  }
  if (value.length != 8) {
    return fallback;
  }
  final int? parsed = int.tryParse(value, radix: 16);
  return parsed == null ? fallback : Color(parsed);
}

String colorToHex(Color color, {bool includeAlpha = true}) {
  final int argb = color.toARGB32();
  final String value = argb.toRadixString(16).padLeft(8, '0').toUpperCase();
  return includeAlpha ? '#$value' : '#${value.substring(2)}';
}
