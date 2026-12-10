import 'package:flutter/material.dart';

import 'catalog_models.dart';

/// Eighteen content-font roles mapped to bundled OFL/UFL families or platform
/// fallbacks. The original APK fonts are not shipped; see
/// `assets/fonts/licenses/` for every bundled license.
abstract final class NoteFontCatalog {
  static const List<NoteFont> all = <NoteFont>[
    NoteFont(
      key: 'manrope',
      label: 'Manrope',
      family: 'Manrope',
      previewText: 'Clean everyday note',
      category: 'Sans serif',
    ),
    NoteFont(
      key: 'manrope_light',
      label: 'Manrope Light',
      family: 'Manrope',
      weight: FontWeight.w200,
      previewText: 'Light and quiet',
      category: 'Sans serif',
    ),
    NoteFont(
      key: 'roboto',
      label: 'Roboto',
      family: 'Manrope',
      previewText: 'Simple body text',
      category: 'Sans serif',
    ),
    NoteFont(
      key: 'solitreo',
      label: 'Solitreo',
      family: 'Solitreo',
      previewText: 'שלום שלום',
      category: 'Handwriting',
    ),
    NoteFont(
      key: 'caveat',
      label: 'Caveat',
      family: 'Caveat',
      previewText: 'Sunday morning notes',
      category: 'Handwriting',
    ),
    NoteFont(
      key: 'patrick_hand',
      label: 'Patrick Hand',
      family: 'PatrickHand',
      previewText: 'A page from my notebook',
      category: 'Handwriting',
    ),
    NoteFont(
      key: 'shadows',
      label: 'Shadows Into Light',
      family: 'ShadowsIntoLight',
      previewText: 'Things worth remembering',
      category: 'Handwriting',
    ),
    NoteFont(
      key: 'gochi',
      label: 'Gochi Hand',
      family: 'GochiHand',
      previewText: 'Quick little thoughts',
      category: 'Handwriting',
    ),
    NoteFont(
      key: 'great_vibes',
      label: 'Great Vibes',
      family: 'GreatVibes',
      previewText: 'With love, always',
      category: 'Script',
    ),
    NoteFont(
      key: 'lobster',
      label: 'Lobster Two',
      family: 'LobsterTwo',
      previewText: 'A bold invitation',
      category: 'Display',
    ),
    NoteFont(
      key: 'hachi',
      label: 'Hachi Maru Pop',
      family: 'HachiMaruPop',
      previewText: 'Cute and playful',
      category: 'Playful',
    ),
    NoteFont(
      key: 'permanent_marker',
      label: 'Permanent Marker',
      family: 'PermanentMarker',
      previewText: 'Do not forget this',
      category: 'Marker',
    ),
    NoteFont(
      key: 'jost',
      label: 'Jost',
      family: 'Jost',
      previewText: 'Modern geometric lines',
      category: 'Sans serif',
    ),
    NoteFont(
      key: 'poppins',
      label: 'Poppins',
      family: 'Poppins',
      previewText: 'Rounded and friendly',
      category: 'Rounded',
    ),
    NoteFont(
      key: 'ubuntu',
      label: 'Ubuntu',
      family: 'Ubuntu',
      previewText: 'Technical but warm',
      category: 'Sans serif',
    ),
    NoteFont(
      key: 'kalam',
      label: 'Kalam',
      family: 'Kalam',
      previewText: 'Letters from the desk',
      category: 'Handwriting',
    ),
    NoteFont(
      key: 'serif',
      label: 'Serif',
      family: 'serif',
      previewText: 'A classic reading voice',
      category: 'System',
    ),
    NoteFont(
      key: 'monospace',
      label: 'Monospace',
      family: 'monospace',
      previewText: 'code, lists, and alignments',
      category: 'System',
    ),
  ];

  static NoteFont byKey(String? key) {
    for (final NoteFont font in all) {
      if (font.key == key) {
        return font;
      }
    }
    return all.first;
  }

  static String labelFor(String? key) => byKey(key).label;

  static List<String> get categories =>
      all.map((NoteFont font) => font.category).toSet().toList(growable: false);

  static TextStyle styleForNote({
    required String? fontKey,
    required double size,
    required double lineHeight,
    Color? color,
  }) {
    return byKey(fontKey).styleFor(size, color: color, height: lineHeight);
  }
}
