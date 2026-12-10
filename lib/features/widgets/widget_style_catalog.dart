import 'widget_models.dart';

/// Section label shown in the style chooser.
enum WidgetStyleGroup {
  base('Base styles'),
  newStyle('New'),
  horizontal('Horizontal layouts'),
  vertical('Vertical layouts'),
  week('Week calendars'),
  month('Month calendars'),
  category('Category layouts'),
  shortcut('Shortcut layouts');

  const WidgetStyleGroup(this.label);

  final String label;
}

/// The drawing recipe used by the Flutter preview and the native renderer.
enum WidgetStyleLayout {
  noteClassic,
  noteHorizontal,
  noteVertical,
  noteBanner,
  noteMinimal,
  noteSticky,
  noteLined,
  notePolaroid,
  noteBubble,
  noteStacked,
  noteTape,
  noteFold,
  calendarGrid,
  calendarDots,
  calendarAgenda,
  calendarMinimal,
  categoryList,
  categoryCards,
  categoryDots,
  categoryMinimal,
  shortcutRow,
  shortcutTiles,
  shortcutCircles,
  shortcutMinimal,
}

/// Decorative paper pattern layered under the widget content.
enum WidgetPattern { none, lines, dots, grid, tape }

/// A named, always-free widget style. Styles are presets; the customizer layers
/// theme, font size, background, image position, and alignment on top.
class WidgetStyle {
  const WidgetStyle({
    required this.id,
    required this.family,
    required this.name,
    required this.group,
    required this.layout,
    this.description = '',
    this.radius = 18,
    this.showFrame = true,
    this.showShadow = true,
    this.accentBar = false,
    this.pattern = WidgetPattern.none,
    this.uppercaseTitle = false,
    this.dense = false,
    this.tintHex,
  });

  final String id;
  final WidgetFamily family;
  final String name;
  final WidgetStyleGroup group;
  final WidgetStyleLayout layout;
  final String description;
  final double radius;
  final bool showFrame;
  final bool showShadow;
  final bool accentBar;
  final WidgetPattern pattern;
  final bool uppercaseTitle;
  final bool dense;
  final String? tintHex;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'family': family.storage,
    'name': name,
    'group': group.name,
    'layout': layout.name,
    'description': description,
    'radius': radius,
    'showFrame': showFrame,
    'showShadow': showShadow,
    'accentBar': accentBar,
    'pattern': pattern.name,
    'uppercaseTitle': uppercaseTitle,
    'dense': dense,
    'tintHex': tintHex,
  };
}

/// 81 original style families: 43 note styles, 20 calendar styles, 10 category
/// styles, and 8 shortcut styles. Themes, font sizes, backgrounds, image
/// positions, and alignment multiply these into well over 150 rendered
/// combinations (CLONE_PLAN.md §3.7 / B.8).
abstract final class WidgetStyleCatalog {
  static final List<WidgetStyle> all = <WidgetStyle>[
    ..._noteStyles(),
    ..._weekStyles(),
    ..._monthStyles(),
    ..._categoryStyles(),
    ..._shortcutStyles(),
  ];

  static final Map<String, WidgetStyle> _byId = <String, WidgetStyle>{
    for (final WidgetStyle style in all) style.id: style,
  };

  static WidgetStyle? byId(String? id) => id == null ? null : _byId[id];

  static WidgetStyle defaultStyle(WidgetFamily family) {
    return _byId[family.defaultStyleId] ?? all.first;
  }

  static List<WidgetStyle> forFamily(WidgetFamily family) {
    return all
        .where((WidgetStyle style) => style.family == family)
        .toList(growable: false);
  }

  static List<WidgetStyleGroup> groupsFor(WidgetFamily family) {
    final Set<WidgetStyleGroup> present = <WidgetStyleGroup>{
      for (final WidgetStyle style in forFamily(family)) style.group,
    };
    return WidgetStyleGroup.values
        .where(present.contains)
        .toList(growable: false);
  }

  static List<WidgetStyle> _noteStyles() {
    const List<String> base = <String>[
      'Classic',
      'Paper card',
      'Sticky note',
      'Lined page',
      'Ink minimal',
      'Soft shadow',
      'Blueprint',
      'Bubble',
      'Stacked',
      'Corner fold',
      'Tape top',
      'Polaroid',
    ];
    const List<String> fresh = <String>['Fresh', 'New minimal'];
    const List<String> horizontal = <String>[
      'Wide classic',
      'Wide paper',
      'Wide sticky',
      'Wide lined',
      'Wide ink',
      'Wide soft',
      'Wide blueprint',
      'Wide bubble',
      'Wide stacked',
      'Wide fold',
      'Wide tape',
      'Wide polaroid',
      'Wide fresh',
      'Wide minimal',
    ];
    const List<String> vertical = <String>[
      'Tall classic',
      'Tall paper',
      'Tall sticky',
      'Tall lined',
      'Tall ink',
      'Tall soft',
      'Tall blueprint',
      'Tall bubble',
      'Tall stacked',
      'Tall fold',
      'Tall tape',
      'Tall polaroid',
      'Tall fresh',
      'Tall minimal',
      'Tall checklist',
    ];

    final List<WidgetStyle> styles = <WidgetStyle>[];
    for (final String name in base) {
      styles.add(
        WidgetStyle(
          id: 'note_${_slug(name)}',
          family: WidgetFamily.note,
          name: name,
          group: WidgetStyleGroup.base,
          layout: _noteLayoutFor(name),
          description: _noteDescription(name),
          radius: _noteRadius(name),
          showFrame: name != 'Ink minimal',
          showShadow: name == 'Soft shadow' || name == 'Paper card',
          accentBar: name == 'Classic' || name == 'Blueprint',
          pattern: _notePatternFor(name),
          uppercaseTitle: name == 'Blueprint',
          dense: name == 'Ink minimal',
          tintHex: name == 'Sticky note' ? '#FFF1A8' : null,
        ),
      );
    }
    for (final String name in fresh) {
      styles.add(
        WidgetStyle(
          id: 'note_new_${_slug(name)}',
          family: WidgetFamily.note,
          name: name,
          group: WidgetStyleGroup.newStyle,
          layout: name == 'Fresh'
              ? WidgetStyleLayout.noteBanner
              : WidgetStyleLayout.noteMinimal,
          description: 'A cleaner, edge-to-edge take on a single note.',
          radius: 20,
          showFrame: false,
          showShadow: false,
          accentBar: name == 'Fresh',
          pattern: name == 'New minimal'
              ? WidgetPattern.none
              : WidgetPattern.none,
          dense: true,
        ),
      );
    }
    for (final String name in horizontal) {
      final String baseName = name.replaceFirst('Wide ', '');
      styles.add(
        WidgetStyle(
          id: 'note_h_${_slug(name)}',
          family: WidgetFamily.note,
          name: name,
          group: WidgetStyleGroup.horizontal,
          layout: WidgetStyleLayout.noteHorizontal,
          description: 'A wide, side-by-side crop for 4 × 2 placements.',
          radius: _noteRadius(baseName),
          showFrame: baseName != 'Ink minimal',
          showShadow: baseName == 'Soft shadow' || baseName == 'Polaroid',
          accentBar: baseName == 'Classic' || baseName == 'Blueprint',
          pattern: _notePatternFor(baseName),
          uppercaseTitle: baseName == 'Blueprint',
          dense: baseName == 'Ink minimal' || baseName == 'Minimal',
          tintHex: baseName == 'Sticky' ? '#FFF1A8' : null,
        ),
      );
    }
    for (final String name in vertical) {
      final String baseName = name.replaceFirst('Tall ', '');
      styles.add(
        WidgetStyle(
          id: 'note_v_${_slug(name)}',
          family: WidgetFamily.note,
          name: name,
          group: WidgetStyleGroup.vertical,
          layout: WidgetStyleLayout.noteVertical,
          description:
              'A taller crop with room for more lines and a checklist.',
          radius: _noteRadius(baseName),
          showFrame: baseName != 'Ink minimal',
          showShadow: baseName == 'Soft shadow',
          accentBar: baseName == 'Classic' || baseName == 'Blueprint',
          pattern: _notePatternFor(baseName),
          uppercaseTitle: baseName == 'Blueprint',
          dense: baseName == 'Ink minimal' || baseName == 'Minimal',
          tintHex: baseName == 'Sticky' ? '#FFF1A8' : null,
        ),
      );
    }
    return styles;
  }

  static List<WidgetStyle> _weekStyles() {
    const List<String> names = <String>[
      'Week strip',
      'Week dots',
      'Week cards',
      'Week bold',
      'Week soft',
      'Week paper',
      'Week mono',
      'Week color',
      'Week minimal',
      'Week agenda',
    ];
    return <WidgetStyle>[
      for (final (int index, String name) in names.indexed)
        WidgetStyle(
          id: 'calendar_week_${_slug(name)}',
          family: WidgetFamily.calendarWeek,
          name: name,
          group: WidgetStyleGroup.week,
          layout: _calendarLayoutFor(name),
          description: 'Seven days with a compact note indicator for each.',
          radius: index == 3 ? 12 : 18,
          showFrame: index != 8,
          showShadow: index == 3 || index == 4,
          accentBar: index == 3 || index == 7,
          pattern: index == 5 ? WidgetPattern.lines : WidgetPattern.none,
          uppercaseTitle: index == 6,
          dense: index == 8,
          tintHex: index == 7 ? '#E6F6FF' : null,
        ),
    ];
  }

  static List<WidgetStyle> _monthStyles() {
    const List<String> names = <String>[
      'Month grid',
      'Month dots',
      'Month cards',
      'Month bold',
      'Month soft',
      'Month paper',
      'Month mono',
      'Month color',
      'Month minimal',
      'Month agenda',
    ];
    return <WidgetStyle>[
      for (final (int index, String name) in names.indexed)
        WidgetStyle(
          id: 'calendar_month_${_slug(name)}',
          family: WidgetFamily.calendarMonth,
          name: name,
          group: WidgetStyleGroup.month,
          layout: _calendarLayoutFor(name),
          description: 'The full month with a dot on every day that has notes.',
          radius: index == 3 ? 12 : 18,
          showFrame: index != 8,
          showShadow: index == 3 || index == 4,
          accentBar: index == 3 || index == 7,
          pattern: index == 5 ? WidgetPattern.lines : WidgetPattern.none,
          uppercaseTitle: index == 6,
          dense: index == 8,
          tintHex: index == 7 ? '#E6F6FF' : null,
        ),
    ];
  }

  static List<WidgetStyle> _categoryStyles() {
    const List<String> names = <String>[
      'Category list',
      'Category cards',
      'Category dots',
      'Category minimal',
      'Category bold',
      'Category soft',
      'Category paper',
      'Category mono',
      'Category color',
      'Category compact',
    ];
    return <WidgetStyle>[
      for (final (int index, String name) in names.indexed)
        WidgetStyle(
          id: 'category_${_slug(name)}',
          family: WidgetFamily.category,
          name: name,
          group: WidgetStyleGroup.category,
          layout: _categoryLayoutFor(name),
          description: 'A short, tappable list of notes inside one category.',
          radius: index == 4 ? 12 : 18,
          showFrame: index != 3,
          showShadow: index == 4 || index == 5,
          accentBar: index == 4 || index == 8,
          pattern: index == 6 ? WidgetPattern.lines : WidgetPattern.none,
          uppercaseTitle: index == 7,
          dense: index == 9,
          tintHex: index == 8 ? '#E6F6FF' : null,
        ),
    ];
  }

  static List<WidgetStyle> _shortcutStyles() {
    const List<String> names = <String>[
      'Quick row',
      'Quick tiles',
      'Quick circles',
      'Quick minimal',
      'Quick bold',
      'Quick soft',
      'Quick paper',
      'Quick color',
    ];
    return <WidgetStyle>[
      for (final (int index, String name) in names.indexed)
        WidgetStyle(
          id: 'shortcut_${_slug(name)}',
          family: WidgetFamily.shortcut,
          name: name,
          group: WidgetStyleGroup.shortcut,
          layout: _shortcutLayoutFor(name),
          description: 'Four quick actions in one narrow strip.',
          radius: index == 4 ? 12 : 18,
          showFrame: index != 3,
          showShadow: index == 4 || index == 5,
          accentBar: index == 4 || index == 7,
          pattern: index == 6 ? WidgetPattern.dots : WidgetPattern.none,
          uppercaseTitle: index == 7,
          dense: index == 3,
          tintHex: index == 7 ? '#E6F6FF' : null,
        ),
    ];
  }

  static WidgetStyleLayout _noteLayoutFor(String name) {
    return switch (name) {
      'Sticky note' => WidgetStyleLayout.noteSticky,
      'Lined page' => WidgetStyleLayout.noteLined,
      'Ink minimal' => WidgetStyleLayout.noteMinimal,
      'Blueprint' => WidgetStyleLayout.noteBanner,
      'Bubble' => WidgetStyleLayout.noteBubble,
      'Stacked' => WidgetStyleLayout.noteStacked,
      'Corner fold' => WidgetStyleLayout.noteFold,
      'Tape top' => WidgetStyleLayout.noteTape,
      'Polaroid' => WidgetStyleLayout.notePolaroid,
      _ => WidgetStyleLayout.noteClassic,
    };
  }

  static String _noteDescription(String name) {
    return switch (name) {
      'Classic' => 'A clean card with a quiet accent bar.',
      'Paper card' => 'Soft paper with a lifted shadow.',
      'Sticky note' => 'A warm yellow square for quick thoughts.',
      'Lined page' => 'Ruled paper behind the note text.',
      'Ink minimal' => 'No frame, no noise, just the words.',
      'Soft shadow' => 'A gentle lift that stays out of the way.',
      'Blueprint' => 'A bold blue band with a monospaced feel.',
      'Bubble' => 'Rounded and friendly, with a tinted title bubble.',
      'Stacked' => 'A second sheet peeking out behind the card.',
      'Corner fold' => 'A folded corner for a paper-note look.',
      'Tape top' => 'A small tape strip holding the note in place.',
      'Polaroid' => 'A photo-first crop with a caption beneath.',
      _ => 'A single note on your home screen.',
    };
  }

  static double _noteRadius(String name) {
    return switch (name) {
      'Ink minimal' => 10,
      'Sticky note' => 8,
      'Bubble' => 26,
      'Polaroid' => 6,
      'Blueprint' => 12,
      _ => 18,
    };
  }

  static WidgetPattern _notePatternFor(String name) {
    return switch (name) {
      'Lined page' => WidgetPattern.lines,
      'Tape top' => WidgetPattern.tape,
      'Blueprint' => WidgetPattern.grid,
      _ => WidgetPattern.none,
    };
  }

  static WidgetStyleLayout _calendarLayoutFor(String name) {
    if (name.contains('Agenda')) {
      return WidgetStyleLayout.calendarAgenda;
    }
    if (name.contains('Dots')) {
      return WidgetStyleLayout.calendarDots;
    }
    if (name.contains('Minimal')) {
      return WidgetStyleLayout.calendarMinimal;
    }
    return WidgetStyleLayout.calendarGrid;
  }

  static WidgetStyleLayout _categoryLayoutFor(String name) {
    if (name.contains('Cards')) {
      return WidgetStyleLayout.categoryCards;
    }
    if (name.contains('Dots')) {
      return WidgetStyleLayout.categoryDots;
    }
    if (name.contains('Minimal') || name.contains('Compact')) {
      return WidgetStyleLayout.categoryMinimal;
    }
    return WidgetStyleLayout.categoryList;
  }

  static WidgetStyleLayout _shortcutLayoutFor(String name) {
    if (name.contains('Tiles')) {
      return WidgetStyleLayout.shortcutTiles;
    }
    if (name.contains('Circles')) {
      return WidgetStyleLayout.shortcutCircles;
    }
    if (name.contains('Minimal')) {
      return WidgetStyleLayout.shortcutMinimal;
    }
    return WidgetStyleLayout.shortcutRow;
  }

  static String _slug(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }
}
