import 'package:flutter/material.dart';

import 'catalog_models.dart';

/// Free drawing backgrounds, pattern stamps, stickers, and washi tapes.
///
/// Each catalog is generated from original shape recipes and emoji/icon
/// primitives so no APK artwork is required.
abstract final class DrawingCatalog {
  static const Map<String, int> backgroundPackSizes = <String, int>{
    'Hot': 60,
    'Simple': 40,
    'Planner': 44,
    'Creative': 40,
    'Study': 40,
    'Work': 20,
  };

  static const Map<String, int> patternPackSize = <String, int>{
    'Basic': 36,
    'Cute': 36,
    'Nature': 36,
    'Festival': 36,
    'Life': 36,
    'Food': 36,
    'Study': 36,
    'Health': 36,
  };

  static const Map<String, int> stickerPackSize = <String, int>{
    'Free': 24,
    'Travel': 36,
    'Plant': 36,
    'Girly': 36,
    'Animal': 36,
    'Food': 36,
    'Memo': 36,
    'Life': 36,
    'Mood': 36,
  };

  static const Map<String, int> tapePackSize = <String, int>{
    'Free': 24,
    'Vintage': 36,
    'Folk': 36,
    'Grid': 36,
    'Cute': 36,
    'Animal': 36,
    'Plant': 36,
    'Festival': 31,
  };

  static const List<IconData> _patternIcons = <IconData>[
    Icons.auto_awesome,
    Icons.star,
    Icons.favorite,
    Icons.circle,
    Icons.change_history,
    Icons.cloud,
    Icons.wb_sunny,
    Icons.nightlight,
    Icons.eco,
    Icons.local_florist,
    Icons.filter_vintage,
    Icons.spa,
    Icons.park,
    Icons.water_drop,
    Icons.air,
    Icons.grain,
    Icons.blur_on,
    Icons.bubble_chart,
    Icons.category,
    Icons.hexagon,
    Icons.interests,
    Icons.scatter_plot,
    Icons.waves,
    Icons.texture,
    Icons.grid_view,
    Icons.circle_outlined,
    Icons.catching_pokemon,
    Icons.sports_basketball,
    Icons.celebration,
    Icons.cake,
    Icons.coffee,
    Icons.restaurant,
    Icons.menu_book,
    Icons.school,
    Icons.fitness_center,
    Icons.medical_services,
  ];

  static final List<DrawingBackground> _backgroundSlots = _buildBackgrounds();
  static final List<DrawingBackground> _backgrounds = _buildUniqueBackgrounds();
  static final List<PatternStamp> _patterns = _buildPatterns();
  static final List<StickerItem> _stickers = _buildStickers();
  static final List<WashiTape> _tapes = _buildTapes();

  static List<DrawingBackground> get backgrounds => _backgrounds;
  static List<DrawingBackground> get backgroundSlots => _backgroundSlots;
  static List<PatternStamp> get patterns => _patterns;
  static List<StickerItem> get stickers => _stickers;
  static List<WashiTape> get tapes => _tapes;

  static const DrawingBackground blank = DrawingBackground(
    id: 20000,
    pack: 'Simple',
    name: 'Blank paper',
    style: DrawingBackgroundStyle.blank,
    paper: Color(0xFFFFFCF8),
    ink: Color(0x33001C30),
  );

  static List<DrawingBackground> backgroundsFor(String pack) => _backgroundSlots
      .where((DrawingBackground item) => item.pack == pack)
      .toList(growable: false);

  static List<DrawingBackground> uniqueBackgroundsFor(String pack) =>
      _backgrounds
          .where((DrawingBackground item) => item.pack == pack)
          .toList(growable: false);

  static List<PatternStamp> patternsFor(String pack) => _patterns
      .where((PatternStamp item) => item.pack == pack)
      .toList(growable: false);

  static List<StickerItem> stickersFor(String pack) => _stickers
      .where((StickerItem item) => item.pack == pack)
      .toList(growable: false);

  static List<WashiTape> tapesFor(String pack) => _tapes
      .where((WashiTape item) => item.pack == pack)
      .toList(growable: false);

  static DrawingBackground? backgroundById(int? id) {
    if (id == null) {
      return null;
    }
    for (final DrawingBackground item in _backgroundSlots) {
      if (item.id == id) {
        return item;
      }
    }
    for (final DrawingBackground item in _backgrounds) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  static List<String> get backgroundPacks =>
      backgroundPackSizes.keys.toList(growable: false);

  static List<String> get patternPacks =>
      patternPackSize.keys.toList(growable: false);

  static List<String> get stickerPacks =>
      stickerPackSize.keys.toList(growable: false);

  static List<String> get tapePacks =>
      tapePackSize.keys.toList(growable: false);

  static List<DrawingBackground> _buildUniqueBackgrounds() {
    final List<DrawingBackground> items = <DrawingBackground>[];
    final List<String> packs = backgroundPackSizes.keys.toList(growable: false);
    const List<Color> papers = <Color>[
      Color(0xFFFFFCF8),
      Color(0xFFFFF7F4),
      Color(0xFFF8FAFF),
      Color(0xFFFFFBF2),
      Color(0xFFF9FCF8),
      Color(0xFFF5F8FB),
    ];
    const List<Color> inks = <Color>[
      Color(0xFF149EFE),
      Color(0xFF001C30),
      Color(0xFFBF8143),
      Color(0xFF36D057),
      Color(0xFF7E51F4),
      Color(0xFFD44A7A),
    ];
    for (int i = 0; i < 184; i++) {
      final DrawingBackgroundStyle style = DrawingBackgroundStyle
          .values[i % DrawingBackgroundStyle.values.length];
      items.add(
        DrawingBackground(
          id: 21001 + i,
          pack: packs[i % packs.length],
          name: '${packs[i % packs.length]} ${style.name} ${i + 1}',
          style: style,
          paper: papers[i % papers.length],
          ink: inks[(i ~/ 2) % inks.length].withValues(alpha: 0.32),
          landscape: i % 4 == 0,
        ),
      );
    }
    return List<DrawingBackground>.unmodifiable(items);
  }

  static List<DrawingBackground> _buildBackgrounds() {
    final List<DrawingBackground> items = <DrawingBackground>[];
    int id = 20001;
    const Map<String, DrawingBackgroundStyle> firstStyle =
        <String, DrawingBackgroundStyle>{
          'Hot': DrawingBackgroundStyle.diary,
          'Simple': DrawingBackgroundStyle.blank,
          'Planner': DrawingBackgroundStyle.planner,
          'Creative': DrawingBackgroundStyle.storyboard,
          'Study': DrawingBackgroundStyle.ruled,
          'Work': DrawingBackgroundStyle.weekly,
        };
    const Map<String, Color> paper = <String, Color>{
      'Hot': Color(0xFFFFF7F4),
      'Simple': Color(0xFFFFFCF8),
      'Planner': Color(0xFFF8FAFF),
      'Creative': Color(0xFFFFFBF2),
      'Study': Color(0xFFF9FCF8),
      'Work': Color(0xFFF5F8FB),
    };
    for (final MapEntry<String, int> pack in backgroundPackSizes.entries) {
      final List<DrawingBackgroundStyle> styles = DrawingBackgroundStyle.values;
      for (int i = 0; i < pack.value; i++) {
        final DrawingBackgroundStyle style = i == 0
            ? firstStyle[pack.key]!
            : styles[(i + pack.key.length) % styles.length];
        items.add(
          DrawingBackground(
            id: id++,
            pack: pack.key,
            name:
                '${pack.key} ${style.name.replaceAll('Grid', 'grid').replaceAll('Diary', 'diary')} ${i + 1}',
            style: style,
            paper: paper[pack.key]!,
            ink: Color.lerp(
              const Color(0xFF149EFE),
              const Color(0xFF001C30),
              (i % 5) / 8,
            )!.withValues(alpha: 0.32),
            landscape: i % 4 == 0,
          ),
        );
      }
    }
    return List<DrawingBackground>.unmodifiable(items);
  }

  static List<PatternStamp> _buildPatterns() {
    final List<PatternStamp> items = <PatternStamp>[];
    int id = 30001;
    final List<Color> colors = <Color>[
      const Color(0xFF149EFE),
      const Color(0xFFFF6B41),
      const Color(0xFFBF8143),
      const Color(0xFF36D057),
      const Color(0xFF7E51F4),
      const Color(0xFFD44A7A),
      const Color(0xFF8998A7),
      const Color(0xFF001C30),
    ];
    int packIndex = 0;
    for (final MapEntry<String, int> pack in patternPackSize.entries) {
      for (int i = 0; i < pack.value; i++) {
        final IconData icon =
            _patternIcons[(i + packIndex * 5) % _patternIcons.length];
        items.add(
          PatternStamp(
            id: id++,
            pack: pack.key,
            name: '${pack.key} ${icon.codePoint.toRadixString(16)}',
            icon: icon,
            color: colors[(i + packIndex) % colors.length],
            alpha: 0.08 + (i % 4) * 0.03,
          ),
        );
      }
      packIndex++;
    }
    return List<PatternStamp>.unmodifiable(items);
  }

  static const Map<String, List<String>> _stickerGlyphs =
      <String, List<String>>{
        'Free': <String>[
          '✏️',
          '📌',
          '💡',
          '⭐',
          '❤️',
          '✅',
          '📎',
          '🔖',
          '🎯',
          '☀️',
          '🌙',
          '☁️',
          '🌈',
          '🔥',
          '✨',
          '🎈',
          '🎉',
          '🍀',
          '🌱',
          '💬',
          '📝',
          '🔍',
          '🏷️',
          '🧷',
        ],
        'Travel': <String>[
          '✈️',
          '🗺️',
          '🧳',
          '🏝️',
          '🏔️',
          '🚂',
          '🚗',
          '🚲',
          '⛵',
          '🗼',
          '🏰',
          '🎡',
          '🎢',
          '🛶',
          '🧭',
          '📷',
          '🎫',
          '🏨',
          '🌍',
          '🌅',
          '🍹',
          '🥐',
          '🛤️',
          '🗽',
          '🏕️',
          '🚕',
          '🛵',
          '🚢',
          '🏖️',
          '🌋',
          '🗿',
          '🎠',
          '🧳',
          '📮',
          '🛂',
          '🌐',
        ],
        'Plant': <String>[
          '🌿',
          '🍃',
          '🌱',
          '🌵',
          '🌴',
          '🌳',
          '🌲',
          '🍀',
          '🌾',
          '🌻',
          '🌷',
          '🌹',
          '🌺',
          '🌸',
          '💐',
          '🪴',
          '🍄',
          '🌼',
          '🪷',
          '🌼',
          '🌳',
          '🍂',
          '🍁',
          '🌰',
          '🌿',
          '🌱',
          '🌵',
          '🪷',
          '🌺',
          '🌻',
          '🌷',
          '🌸',
          '🍀',
          '🌾',
          '🪴',
          '🍄',
        ],
        'Girly': <String>[
          '💖',
          '💅',
          '👛',
          '👠',
          '💄',
          '🎀',
          '👜',
          '💍',
          '🌷',
          '🧸',
          '🪞',
          '👗',
          '💎',
          '🫧',
          '🎀',
          '💕',
          '🦋',
          '🌺',
          '🧁',
          '🍓',
          '💐',
          '💝',
          '🪄',
          '👒',
          '💋',
          '🩰',
          '🛍️',
          '🎀',
          '💗',
          '🌷',
          '🧴',
          '💅',
          '🪞',
          '👛',
          '💎',
          '🦋',
        ],
        'Animal': <String>[
          '🐶',
          '🐱',
          '🐭',
          '🐹',
          '🐰',
          '🦊',
          '🐻',
          '🐼',
          '🐨',
          '🐯',
          '🦁',
          '🐮',
          '🐷',
          '🐸',
          '🐵',
          '🐔',
          '🐧',
          '🐦',
          '🦆',
          '🦉',
          '🦄',
          '🐝',
          '🦋',
          '🐢',
          '🐙',
          '🐬',
          '🐳',
          '🦭',
          '🦦',
          '🦥',
          '🦔',
          '🐿️',
          '🦌',
          '🐑',
          '🦒',
          '🦓',
        ],
        'Food': <String>[
          '🍎',
          '🍊',
          '🍋',
          '🍉',
          '🍇',
          '🍓',
          '🫐',
          '🍒',
          '🍑',
          '🥐',
          '🍞',
          '🧀',
          '🍳',
          '🥗',
          '🍜',
          '🍣',
          '🍕',
          '🍔',
          '🌮',
          '🍰',
          '🧁',
          '🍪',
          '🍩',
          '🍫',
          '🍿',
          '☕',
          '🍵',
          '🥤',
          '🍦',
          '🍧',
          '🍓',
          '🥑',
          '🍅',
          '🥕',
          '🌽',
          '🍯',
        ],
        'Memo': <String>[
          '📝',
          '📌',
          '📎',
          '📋',
          '🗒️',
          '📄',
          '📑',
          '🔖',
          '📁',
          '🗂️',
          '📅',
          '📆',
          '🖇️',
          '📏',
          '✂️',
          '🖊️',
          '✏️',
          '🖍️',
          '🖌️',
          '📐',
          '🔍',
          '💡',
          '⌛',
          '⏰',
          '📢',
          '📣',
          '💬',
          '🗯️',
          '📊',
          '📈',
          '📉',
          '🗃️',
          '📦',
          '📬',
          '📮',
          '🏷️',
        ],
        'Life': <String>[
          '🏡',
          '🛋️',
          '🪑',
          '🛏️',
          '🚪',
          '🪟',
          '🕯️',
          '💡',
          '🧺',
          '🧹',
          '🪴',
          '☕',
          '🍽️',
          '🥂',
          '🎵',
          '🎧',
          '📚',
          '🖼️',
          '🧸',
          '🕰️',
          '🪞',
          '🛁',
          '🧴',
          '🧼',
          '🌤️',
          '🌙',
          '🍃',
          '🫖',
          '🧶',
          '🪡',
          '🎨',
          '🪄',
          '📷',
          '🚲',
          '🌷',
          '💌',
        ],
        'Mood': <String>[
          '😀',
          '😄',
          '😊',
          '🙂',
          '😌',
          '😍',
          '🥰',
          '😘',
          '🤩',
          '😎',
          '🤔',
          '😴',
          '🥱',
          '😮',
          '😢',
          '😭',
          '😤',
          '😠',
          '😱',
          '😅',
          '🙃',
          '🫠',
          '🥲',
          '😇',
          '🤗',
          '🤭',
          '😶',
          '🫡',
          '🤯',
          '🥳',
          '😋',
          '😜',
          '🤪',
          '😏',
          '🫶',
          '💭',
        ],
      };

  static List<StickerItem> _buildStickers() {
    final List<StickerItem> items = <StickerItem>[];
    int id = 40001;
    for (final MapEntry<String, int> pack in stickerPackSize.entries) {
      final List<String> glyphs = _stickerGlyphs[pack.key]!;
      for (int i = 0; i < pack.value; i++) {
        items.add(
          StickerItem(
            id: id++,
            pack: pack.key,
            name: '${pack.key} sticker ${i + 1}',
            glyph: glyphs[i % glyphs.length],
          ),
        );
      }
    }
    return List<StickerItem>.unmodifiable(items);
  }

  static List<WashiTape> _buildTapes() {
    final List<WashiTape> items = <WashiTape>[];
    int id = 50001;
    const Map<String, double> hue = <String, double>{
      'Free': 198,
      'Vintage': 36,
      'Folk': 8,
      'Grid': 210,
      'Cute': 334,
      'Animal': 28,
      'Plant': 126,
      'Festival': 352,
    };
    int packIndex = 0;
    for (final MapEntry<String, int> pack in tapePackSize.entries) {
      for (int i = 0; i < pack.value; i++) {
        final double h = (hue[pack.key]! + (i % 6) * 8) % 360;
        final Color a = HSVColor.fromAHSV(
          1,
          h,
          0.28 + (i % 3) * 0.12,
          0.97,
        ).toColor();
        final Color b = HSVColor.fromAHSV(
          1,
          (h + 24) % 360,
          0.22 + (i % 4) * 0.1,
          0.9,
        ).toColor();
        items.add(
          WashiTape(
            id: id++,
            pack: pack.key,
            name: '${pack.key} tape ${i + 1}',
            colors: <Color>[a, b],
            pattern: WashiPattern
                .values[(i + packIndex) % WashiPattern.values.length],
          ),
        );
      }
      packIndex++;
    }
    return List<WashiTape>.unmodifiable(items);
  }
}
