import 'package:flutter/material.dart';

/// Fixed content palettes observed in the source app.
///
/// The 120-swatch grid is shared by text color, text highlighting, drawing,
/// category colors, and widget accents.
abstract final class AppPalette {
  static const List<List<Color>> swatches = <List<Color>>[
    <Color>[
      Color(0xFFD2EEFD),
      Color(0xFFD5E1FC),
      Color(0xFFD6C9FA),
      Color(0xFFE9CBFB),
      Color(0xFFF2D4DF),
      Color(0xFFF9DCD9),
      Color(0xFFFAE3D7),
      Color(0xFFFBECD6),
      Color(0xFFFCF2D8),
      Color(0xFFFDFCE0),
    ],
    <Color>[
      Color(0xFFF7F9DE),
      Color(0xFFE1EDD6),
      Color(0xFFA5E0F9),
      Color(0xFFADC5FA),
      Color(0xFFAB8DF6),
      Color(0xFFD695F7),
      Color(0xFFE8A7BF),
      Color(0xFFF4B8B1),
      Color(0xFFF6C7AF),
      Color(0xFFF8DAAE),
    ],
    <Color>[
      Color(0xFFF9E4AF),
      Color(0xFFFEFBC0),
      Color(0xFFF2F6BE),
      Color(0xFFD2E7B9),
      Color(0xFF78D3F7),
      Color(0xFF7FA5F8),
      Color(0xFF7E51F4),
      Color(0xFFC45FF5),
      Color(0xFFDE789D),
      Color(0xFFEF9286),
    ],
    <Color>[
      Color(0xFFF2A984),
      Color(0xFFF6C983),
      Color(0xFFF8DA85),
      Color(0xFFFEF9A0),
      Color(0xFFEBF19B),
      Color(0xFFBADB93),
      Color(0xFF5AC4F6),
      Color(0xFF4F85F5),
      Color(0xFF5832E2),
      Color(0xFFAF42EA),
    ],
    <Color>[
      Color(0xFFD44A7A),
      Color(0xFFEC6C58),
      Color(0xFFEF8C56),
      Color(0xFFF3B757),
      Color(0xFFF6CD5B),
      Color(0xFFFDF780),
      Color(0xFFE6EE7A),
      Color(0xFFA3D16E),
      Color(0xFF479ED3),
      Color(0xFF285FF4),
    ],
    <Color>[
      Color(0xFF4724AB),
      Color(0xFF8C33B5),
      Color(0xFFAA395D),
      Color(0xFFEB512E),
      Color(0xFFED732E),
      Color(0xFFF2AE3D),
      Color(0xFFF4C944),
      Color(0xFFFDFB67),
      Color(0xFFDCEB5C),
      Color(0xFF85B952),
    ],
    <Color>[
      Color(0xFF3D8AB0),
      Color(0xFF2354CE),
      Color(0xFF331B8E),
      Color(0xFF702898),
      Color(0xFF8C2E4F),
      Color(0xFFCF3A20),
      Color(0xFFCA5A24),
      Color(0xFFC7862E),
      Color(0xFFC99F35),
      Color(0xFFF3EC4E),
    ],
    <Color>[
      Color(0xFFC5D047),
      Color(0xFF729B44),
      Color(0xFF2E6C8B),
      Color(0xFF1941A2),
      Color(0xFF280B72),
      Color(0xFF591E77),
      Color(0xFF6F223D),
      Color(0xFFA62C17),
      Color(0xFFA0451A),
      Color(0xFFA06B23),
    ],
    <Color>[
      Color(0xFF9F7D28),
      Color(0xFFC2BC3C),
      Color(0xFF9DA436),
      Color(0xFF587934),
      Color(0xFF1E4C62),
      Color(0xFF102E76),
      Color(0xFF180B4E),
      Color(0xFF3F1255),
      Color(0xFF4E1629),
      Color(0xFF781E0E),
    ],
    <Color>[
      Color(0xFF712F0F),
      Color(0xFF734C16),
      Color(0xFF73591A),
      Color(0xFF8B8629),
      Color(0xFF707625),
      Color(0xFF3F5623),
      Color(0xFF143648),
      Color(0xFF081C53),
      Color(0xFF0F0538),
      Color(0xFF2A093A),
    ],
    <Color>[
      Color(0xFF360C1B),
      Color(0xFF541107),
      Color(0xFF532008),
      Color(0xFF53350D),
      Color(0xFF523E0F),
      Color(0xFF65611B),
      Color(0xFF505518),
      Color(0xFF2B3D16),
      Color(0xFFFFFFFF),
      Color(0xFFEBEBEB),
    ],
    <Color>[
      Color(0xFFD6D6D6),
      Color(0xFFC2C2C2),
      Color(0xFFADADAD),
      Color(0xFF999999),
      Color(0xFF858585),
      Color(0xFF707070),
      Color(0xFF5C5C5C),
      Color(0xFF474747),
      Color(0xFF333333),
      Color(0xFF000000),
    ],
  ];

  /// Default drawing pen colors.
  static const List<Color> drawingPens = <Color>[
    Color(0xFF252525),
    Color(0xFFEA4B41),
    Color(0xFFFFBB41),
    Color(0xFFFFF52C),
    Color(0xFF36D057),
    Color(0xFF5195F7),
    Color(0xFFA03DF6),
  ];

  /// Category presets.
  static const List<Color> categoryPresets = <Color>[
    Color(0xFF149EFE),
    Color(0xFF36D057),
    Color(0xFFF6C983),
    Color(0xFFEF8C56),
    Color(0xFFEC6C58),
    Color(0xFFD44A7A),
    Color(0xFF7E51F4),
    Color(0xFF8998A7),
  ];

  static List<Color> get flat => <Color>[
    for (final List<Color> row in swatches) ...row,
  ];

  static String hex(Color color) {
    final int argb = color.toARGB32();
    return '#${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }

  /// Short hex value for swatch labels.
  static String shortHex(Color color) {
    final String full = hex(color);
    return full.startsWith('#FF') ? '#${full.substring(3)}' : full;
  }
}
