import 'dart:convert';

import 'package:flutter/material.dart';

/// Families exposed by the home-screen widget flows (S-39..S-42).
enum WidgetFamily {
  note(
    storage: 'note',
    label: 'Note',
    description: 'One note, checklist, or thought at a glance.',
    icon: Icons.sticky_note_2_outlined,
    columns: 4,
    rows: 2,
  ),
  category(
    storage: 'category',
    label: 'Category',
    description: 'A short list from one category you choose.',
    icon: Icons.folder_outlined,
    columns: 4,
    rows: 3,
  ),
  calendarMonth(
    storage: 'calendar_month',
    label: 'Calendar · month',
    description: 'A full month with dots for days that hold notes.',
    icon: Icons.calendar_month_rounded,
    columns: 4,
    rows: 5,
  ),
  calendarWeek(
    storage: 'calendar_week',
    label: 'Calendar · week',
    description: 'Seven days, today, and quick access to the calendar.',
    icon: Icons.view_week_outlined,
    columns: 4,
    rows: 3,
  ),
  shortcut(
    storage: 'shortcut',
    label: 'Shortcut',
    description:
        'One-tap capture for a note, checklist, drawing, or voice memo.',
    icon: Icons.bolt_rounded,
    columns: 4,
    rows: 1,
  );

  const WidgetFamily({
    required this.storage,
    required this.label,
    required this.description,
    required this.icon,
    required this.columns,
    required this.rows,
  });

  final String storage;
  final String label;
  final String description;
  final IconData icon;
  final int columns;
  final int rows;

  String get defaultStyleId => switch (this) {
    WidgetFamily.note => 'note_classic',
    WidgetFamily.category => 'category_category_list',
    WidgetFamily.calendarMonth => 'calendar_month_month_grid',
    WidgetFamily.calendarWeek => 'calendar_week_week_strip',
    WidgetFamily.shortcut => 'shortcut_quick_row',
  };

  String get providerName => switch (this) {
    WidgetFamily.note => 'NoteWidgetProvider',
    WidgetFamily.category => 'CategoryWidgetProvider',
    WidgetFamily.calendarMonth => 'CalendarMonthWidgetProvider',
    WidgetFamily.calendarWeek => 'CalendarWeekWidgetProvider',
    WidgetFamily.shortcut => 'ShortcutWidgetProvider',
  };

  /// `home_widget` resolves simple names against the application id, but the
  /// providers live in the `.widgets` package, so pass the full class name.
  String get androidProviderClass =>
      'com.mynotes.easynotes_clone.widgets.$providerName';

  String get iOSWidgetName => switch (this) {
    WidgetFamily.note => 'MyNotesNoteWidget',
    WidgetFamily.category => 'MyNotesCategoryWidget',
    WidgetFamily.calendarMonth => 'MyNotesCalendarMonthWidget',
    WidgetFamily.calendarWeek => 'MyNotesCalendarWeekWidget',
    WidgetFamily.shortcut => 'MyNotesShortcutWidget',
  };

  String get sizeLabel => '$columns × $rows';

  double get aspectRatio => columns / rows;

  bool get isCalendar =>
      this == WidgetFamily.calendarMonth || this == WidgetFamily.calendarWeek;

  static WidgetFamily fromStorage(String? value) {
    for (final WidgetFamily family in WidgetFamily.values) {
      if (family.storage == value) {
        return family;
      }
    }
    return WidgetFamily.note;
  }

  /// Order used by the picker. Calendar week follows month so the two
  /// calendar cards can sit together.
  static const List<WidgetFamily> pickerOrder = <WidgetFamily>[
    WidgetFamily.note,
    WidgetFamily.category,
    WidgetFamily.calendarMonth,
    WidgetFamily.calendarWeek,
    WidgetFamily.shortcut,
  ];
}

/// Surface palette for a home-screen widget (F-068).
enum WidgetTheme {
  system('system', 'Match app'),
  paper('paper', 'Paper'),
  white('white', 'White'),
  dark('dark', 'Dark'),
  sky('sky', 'Sky tint'),
  category('category', 'Category color');

  const WidgetTheme(this.storage, this.label);

  final String storage;
  final String label;

  static WidgetTheme fromStorage(String? value) {
    for (final WidgetTheme theme in WidgetTheme.values) {
      if (theme.storage == value) {
        return theme;
      }
    }
    return WidgetTheme.paper;
  }
}

/// Font scale applied to every text element in a widget.
enum WidgetFontScale {
  small('small', 'Small', 0.86),
  medium('medium', 'Medium', 1),
  large('large', 'Large', 1.18),
  extraLarge('xlarge', 'Extra large', 1.36);

  const WidgetFontScale(this.storage, this.label, this.scale);

  final String storage;
  final String label;
  final double scale;

  static WidgetFontScale fromStorage(String? value) {
    for (final WidgetFontScale scale in WidgetFontScale.values) {
      if (scale.storage == value) {
        return scale;
      }
    }
    return WidgetFontScale.medium;
  }
}

/// Nine image positions plus "no image" (F-064/F-068).
enum WidgetImagePosition {
  none('none', 'No image', Alignment.center),
  topStart('top_start', 'Top left', Alignment.topLeft),
  topCenter('top_center', 'Top center', Alignment.topCenter),
  topEnd('top_end', 'Top right', Alignment.topRight),
  centerStart('center_start', 'Left', Alignment.centerLeft),
  center('center', 'Center', Alignment.center),
  centerEnd('center_end', 'Right', Alignment.centerRight),
  bottomStart('bottom_start', 'Bottom left', Alignment.bottomLeft),
  bottomCenter('bottom_center', 'Bottom center', Alignment.bottomCenter),
  bottomEnd('bottom_end', 'Bottom right', Alignment.bottomRight);

  const WidgetImagePosition(this.storage, this.label, this.alignment);

  final String storage;
  final String label;
  final Alignment alignment;

  bool get hasImage => this != WidgetImagePosition.none;

  bool get isTop =>
      this == WidgetImagePosition.topStart ||
      this == WidgetImagePosition.topCenter ||
      this == WidgetImagePosition.topEnd;

  bool get isBottom =>
      this == WidgetImagePosition.bottomStart ||
      this == WidgetImagePosition.bottomCenter ||
      this == WidgetImagePosition.bottomEnd;

  bool get isLeft =>
      this == WidgetImagePosition.centerStart ||
      this == WidgetImagePosition.topStart ||
      this == WidgetImagePosition.bottomStart;

  bool get isRight =>
      this == WidgetImagePosition.centerEnd ||
      this == WidgetImagePosition.topEnd ||
      this == WidgetImagePosition.bottomEnd;

  bool get isCentered =>
      this == WidgetImagePosition.center ||
      this == WidgetImagePosition.topCenter ||
      this == WidgetImagePosition.bottomCenter;

  static WidgetImagePosition fromStorage(String? value) {
    for (final WidgetImagePosition position in WidgetImagePosition.values) {
      if (position.storage == value) {
        return position;
      }
    }
    return WidgetImagePosition.none;
  }
}

/// Paper treatment behind the widget content.
enum WidgetBackground {
  none('none', 'Plain'),
  lines('lines', 'Lined paper'),
  dots('dots', 'Dot grid'),
  grid('grid', 'Graph paper'),
  photo('photo', 'Photo wash');

  const WidgetBackground(this.storage, this.label);

  final String storage;
  final String label;

  static WidgetBackground fromStorage(String? value) {
    for (final WidgetBackground background in WidgetBackground.values) {
      if (background.storage == value) {
        return background;
      }
    }
    return WidgetBackground.none;
  }
}

/// Text alignment inside note and category widgets.
enum WidgetAlignmentOption {
  start('start', 'Start', TextAlign.start),
  center('center', 'Center', TextAlign.center),
  end('end', 'End', TextAlign.end);

  const WidgetAlignmentOption(this.storage, this.label, this.textAlign);

  final String storage;
  final String label;
  final TextAlign textAlign;

  static WidgetAlignmentOption fromStorage(String? value) {
    for (final WidgetAlignmentOption alignment
        in WidgetAlignmentOption.values) {
      if (alignment.storage == value) {
        return alignment;
      }
    }
    return WidgetAlignmentOption.start;
  }
}

/// Whether a note widget shows the note body or its checklist rows.
enum WidgetNoteContent {
  note('note', 'Note text'),
  checklist('checklist', 'Checklist');

  const WidgetNoteContent(this.storage, this.label);

  final String storage;
  final String label;

  static WidgetNoteContent fromStorage(String? value) {
    return value == 'checklist'
        ? WidgetNoteContent.checklist
        : WidgetNoteContent.note;
  }
}

/// Four quick-capture actions for the shortcut widget (F-067).
enum WidgetShortcutAction {
  newNote('note', 'New note', Icons.edit_note_rounded, 'text', 'Note'),
  newChecklist(
    'checklist',
    'New checklist',
    Icons.checklist_rounded,
    'checklist',
    'List',
  ),
  newDrawing('drawing', 'New drawing', Icons.brush_rounded, 'drawing', 'Draw'),
  newAudio('audio', 'New voice note', Icons.mic_none_rounded, 'audio', 'Voice');

  const WidgetShortcutAction(
    this.storage,
    this.label,
    this.icon,
    this.capture,
    this.shortLabel,
  );

  final String storage;
  final String label;
  final IconData icon;
  final String capture;
  final String shortLabel;

  static WidgetShortcutAction fromStorage(String? value) {
    for (final WidgetShortcutAction action in WidgetShortcutAction.values) {
      if (action.storage == value) {
        return action;
      }
    }
    return WidgetShortcutAction.newNote;
  }
}

/// Everything the user can change about one widget instance.
@immutable
class WidgetConfig {
  const WidgetConfig({
    this.styleId = 'note_classic',
    this.theme = WidgetTheme.paper,
    this.fontScale = WidgetFontScale.medium,
    this.imagePosition = WidgetImagePosition.none,
    this.background = WidgetBackground.none,
    this.alignment = WidgetAlignmentOption.start,
    this.noteContent = WidgetNoteContent.note,
    this.shortcutAction = WidgetShortcutAction.newNote,
  });

  factory WidgetConfig.fromJson(Map<String, dynamic> json) {
    return WidgetConfig(
      styleId: json['styleId'] as String? ?? 'note_classic',
      theme: WidgetTheme.fromStorage(json['theme'] as String?),
      fontScale: WidgetFontScale.fromStorage(json['fontScale'] as String?),
      imagePosition: WidgetImagePosition.fromStorage(
        json['imagePosition'] as String?,
      ),
      background: WidgetBackground.fromStorage(json['background'] as String?),
      alignment: WidgetAlignmentOption.fromStorage(
        json['alignment'] as String?,
      ),
      noteContent: WidgetNoteContent.fromStorage(
        json['noteContent'] as String?,
      ),
      shortcutAction: WidgetShortcutAction.fromStorage(
        json['shortcutAction'] as String?,
      ),
    );
  }

  final String styleId;
  final WidgetTheme theme;
  final WidgetFontScale fontScale;
  final WidgetImagePosition imagePosition;
  final WidgetBackground background;
  final WidgetAlignmentOption alignment;
  final WidgetNoteContent noteContent;
  final WidgetShortcutAction shortcutAction;

  WidgetConfig copyWith({
    String? styleId,
    WidgetTheme? theme,
    WidgetFontScale? fontScale,
    WidgetImagePosition? imagePosition,
    WidgetBackground? background,
    WidgetAlignmentOption? alignment,
    WidgetNoteContent? noteContent,
    WidgetShortcutAction? shortcutAction,
  }) {
    return WidgetConfig(
      styleId: styleId ?? this.styleId,
      theme: theme ?? this.theme,
      fontScale: fontScale ?? this.fontScale,
      imagePosition: imagePosition ?? this.imagePosition,
      background: background ?? this.background,
      alignment: alignment ?? this.alignment,
      noteContent: noteContent ?? this.noteContent,
      shortcutAction: shortcutAction ?? this.shortcutAction,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'styleId': styleId,
      'theme': theme.storage,
      'fontScale': fontScale.storage,
      'imagePosition': imagePosition.storage,
      'background': background.storage,
      'alignment': alignment.storage,
      'noteContent': noteContent.storage,
      'shortcutAction': shortcutAction.storage,
    };
  }

  @override
  bool operator ==(Object other) {
    return other is WidgetConfig &&
        other.styleId == styleId &&
        other.theme == theme &&
        other.fontScale == fontScale &&
        other.imagePosition == imagePosition &&
        other.background == background &&
        other.alignment == alignment &&
        other.noteContent == noteContent &&
        other.shortcutAction == shortcutAction;
  }

  @override
  int get hashCode => Object.hash(
    styleId,
    theme,
    fontScale,
    imagePosition,
    background,
    alignment,
    noteContent,
    shortcutAction,
  );
}

/// An unsaved widget design passed between the picker and customizer.
@immutable
class WidgetDraft {
  const WidgetDraft({
    required this.family,
    required this.config,
    this.noteId,
    this.categoryId,
  });

  factory WidgetDraft.defaults(
    WidgetFamily family, {
    int? noteId,
    int? categoryId,
  }) {
    return WidgetDraft(
      family: family,
      config: WidgetConfig(styleId: family.defaultStyleId),
      noteId: noteId,
      categoryId: categoryId,
    );
  }

  factory WidgetDraft.fromWidget(AppWidget widget) {
    return WidgetDraft(
      family: widget.family,
      config: widget.config,
      noteId: widget.noteId,
      categoryId: widget.categoryId,
    );
  }

  final WidgetFamily family;
  final WidgetConfig config;
  final int? noteId;
  final int? categoryId;

  WidgetDraft copyWith({
    WidgetFamily? family,
    WidgetConfig? config,
    int? noteId,
    int? categoryId,
    bool clearNote = false,
    bool clearCategory = false,
  }) {
    return WidgetDraft(
      family: family ?? this.family,
      config: config ?? this.config,
      noteId: clearNote ? null : (noteId ?? this.noteId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WidgetDraft &&
        other.family == family &&
        other.config == config &&
        other.noteId == noteId &&
        other.categoryId == categoryId;
  }

  @override
  int get hashCode => Object.hash(family, config, noteId, categoryId);
}

/// A persisted `app_widgets` row joined with its note and category labels.
@immutable
class AppWidget {
  const AppWidget({
    required this.id,
    required this.family,
    required this.config,
    required this.createdAt,
    required this.updatedAt,
    this.platformWidgetId,
    this.noteId,
    this.categoryId,
    this.noteTitle,
    this.noteUuid,
    this.categoryName,
    this.categoryColorHex,
  });

  factory AppWidget.fromRow(Map<String, Object?> row) {
    final Map<String, dynamic> raw = _decodeMap(row['config_json'] as String?);
    final WidgetFamily family = WidgetFamily.fromStorage(
      row['family'] as String?,
    );
    final String styleId =
        row['style_id'] as String? ??
        raw['styleId'] as String? ??
        family.defaultStyleId;
    final WidgetConfig config = WidgetConfig.fromJson(
      raw,
    ).copyWith(styleId: styleId);
    return AppWidget(
      id: row['id'] as int,
      platformWidgetId: row['platform_widget_id'] as String?,
      family: family,
      config: config,
      noteId: (row['note_id'] as num?)?.toInt(),
      categoryId: (row['category_id'] as num?)?.toInt(),
      noteTitle: row['note_title'] as String?,
      noteUuid: row['note_uuid'] as String?,
      categoryName: row['category_name'] as String?,
      categoryColorHex: row['category_color'] as String?,
      createdAt: _date(row['created_at']),
      updatedAt: _date(row['updated_at']),
    );
  }

  final int id;
  final String? platformWidgetId;
  final WidgetFamily family;
  final WidgetConfig config;
  final int? noteId;
  final int? categoryId;
  final String? noteTitle;
  final String? noteUuid;
  final String? categoryName;
  final String? categoryColorHex;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayName {
    return switch (family) {
      WidgetFamily.note => _clean(noteTitle) ?? 'Note widget',
      WidgetFamily.category => _clean(categoryName) ?? 'Category widget',
      WidgetFamily.calendarMonth => 'Month calendar',
      WidgetFamily.calendarWeek => 'Week calendar',
      WidgetFamily.shortcut => 'Quick capture',
    };
  }

  String get displayDetail {
    return switch (family) {
      WidgetFamily.note => noteId == null ? 'No note selected' : 'Single note',
      WidgetFamily.category =>
        categoryId == null ? 'No category selected' : 'Category list',
      WidgetFamily.calendarMonth => '4 × 5 · note dots',
      WidgetFamily.calendarWeek => '4 × 3 · seven days',
      WidgetFamily.shortcut => '4 × 1 · quick capture',
    };
  }

  Color? get categoryColor {
    final String? hex = categoryColorHex;
    if (hex == null || hex.isEmpty) {
      return null;
    }
    final String value = hex.replaceFirst('#', '');
    final int? parsed = int.tryParse(value, radix: 16);
    if (parsed == null) {
      return null;
    }
    return Color(0xFF000000 | parsed);
  }
}

/// One checklist row shown by a note widget.
@immutable
class WidgetChecklistLine {
  const WidgetChecklistLine({required this.text, required this.checked});

  final String text;
  final bool checked;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'text': text,
    'checked': checked,
  };
}

/// One note row shown by a category widget.
@immutable
class WidgetNoteLine {
  const WidgetNoteLine({
    required this.title,
    this.subtitle = '',
    this.noteId,
    this.noteUuid,
  });

  final String title;
  final String subtitle;
  final int? noteId;
  final String? noteUuid;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'title': title,
    'subtitle': subtitle,
    'noteId': noteId,
    'noteUuid': noteUuid,
  };
}

/// Fully resolved content used by both the Flutter preview and native widgets.
@immutable
class WidgetPreviewData {
  const WidgetPreviewData({
    required this.title,
    this.subtitle = '',
    this.body = '',
    this.checklist = const <WidgetChecklistLine>[],
    this.notes = const <WidgetNoteLine>[],
    this.noteId,
    this.noteUuid,
    this.categoryName,
    this.categoryColorHex,
    this.imagePath,
    this.calendarCounts = const <DateTime, int>{},
    this.month,
    this.today,
    this.shortcutAction = WidgetShortcutAction.newNote,
    this.noteContent = WidgetNoteContent.note,
  });

  factory WidgetPreviewData.sample(WidgetFamily family) {
    final DateTime now = DateTime.now();
    final DateTime month = DateTime(now.year, now.month);
    switch (family) {
      case WidgetFamily.note:
        return const WidgetPreviewData(
          title: 'Weekend groceries',
          subtitle: 'Shopping',
          body: 'Oat milk, lemons, basil, and a loaf of sourdough.',
          checklist: <WidgetChecklistLine>[
            WidgetChecklistLine(text: 'Oat milk', checked: true),
            WidgetChecklistLine(text: 'Lemons', checked: false),
            WidgetChecklistLine(text: 'Basil', checked: false),
            WidgetChecklistLine(text: 'Sourdough', checked: false),
          ],
        );
      case WidgetFamily.category:
        return const WidgetPreviewData(
          title: 'Ideas',
          subtitle: '12 notes',
          categoryName: 'Ideas',
          categoryColorHex: '#149EFE',
          notes: <WidgetNoteLine>[
            WidgetNoteLine(
              title: 'Window seat reading nook',
              subtitle: 'Home · 2 days ago',
            ),
            WidgetNoteLine(
              title: 'A slower Sunday',
              subtitle: 'Journal · yesterday',
            ),
            WidgetNoteLine(
              title: 'Garden herbs to try',
              subtitle: 'List · Monday',
            ),
          ],
        );
      case WidgetFamily.calendarMonth:
      case WidgetFamily.calendarWeek:
        final Map<DateTime, int> counts = <DateTime, int>{};
        for (int i = 0; i < 12; i++) {
          final int day = 2 + i * 2;
          counts[DateTime(now.year, now.month, day)] = (i % 3) + 1;
        }
        counts[DateTime(now.year, now.month, now.day)] = 3;
        return WidgetPreviewData(
          title: family == WidgetFamily.calendarMonth
              ? 'This month'
              : 'This week',
          subtitle: '3 notes today',
          calendarCounts: counts,
          month: month,
          today: DateTime(now.year, now.month, now.day),
        );
      case WidgetFamily.shortcut:
        return const WidgetPreviewData(
          title: 'Quick capture',
          subtitle: 'One tap to begin',
          shortcutAction: WidgetShortcutAction.newNote,
        );
    }
  }

  final String title;
  final String subtitle;
  final String body;
  final List<WidgetChecklistLine> checklist;
  final List<WidgetNoteLine> notes;
  final int? noteId;
  final String? noteUuid;
  final String? categoryName;
  final String? categoryColorHex;
  final String? imagePath;
  final Map<DateTime, int> calendarCounts;
  final DateTime? month;
  final DateTime? today;
  final WidgetShortcutAction shortcutAction;
  final WidgetNoteContent noteContent;

  WidgetPreviewData copyWith({
    String? title,
    String? subtitle,
    String? body,
    List<WidgetChecklistLine>? checklist,
    List<WidgetNoteLine>? notes,
    int? noteId,
    String? noteUuid,
    String? categoryName,
    String? categoryColorHex,
    String? imagePath,
    Map<DateTime, int>? calendarCounts,
    DateTime? month,
    DateTime? today,
    WidgetShortcutAction? shortcutAction,
    WidgetNoteContent? noteContent,
  }) {
    return WidgetPreviewData(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      body: body ?? this.body,
      checklist: checklist ?? this.checklist,
      notes: notes ?? this.notes,
      noteId: noteId ?? this.noteId,
      noteUuid: noteUuid ?? this.noteUuid,
      categoryName: categoryName ?? this.categoryName,
      categoryColorHex: categoryColorHex ?? this.categoryColorHex,
      imagePath: imagePath ?? this.imagePath,
      calendarCounts: calendarCounts ?? this.calendarCounts,
      month: month ?? this.month,
      today: today ?? this.today,
      shortcutAction: shortcutAction ?? this.shortcutAction,
      noteContent: noteContent ?? this.noteContent,
    );
  }

  Map<String, dynamic> toJson(WidgetFamily family, WidgetConfig config) {
    final DateTime? monthValue = month;
    return <String, dynamic>{
      'family': family.storage,
      'styleId': config.styleId,
      'theme': config.theme.storage,
      'fontScale': config.fontScale.storage,
      'imagePosition': config.imagePosition.storage,
      'background': config.background.storage,
      'alignment': config.alignment.storage,
      'noteContent': config.noteContent.storage,
      'shortcutAction': config.shortcutAction.storage,
      'title': title,
      'subtitle': subtitle,
      'body': body,
      'noteId': noteId,
      'noteUuid': noteUuid,
      'categoryName': categoryName,
      'categoryColor': categoryColorHex,
      'imagePath': imagePath,
      'checklist': checklist
          .map((WidgetChecklistLine item) => item.toJson())
          .toList(growable: false),
      'notes': notes
          .map((WidgetNoteLine note) => note.toJson())
          .toList(growable: false),
      'calendarMonth': monthValue == null
          ? null
          : '${monthValue.year.toString().padLeft(4, '0')}-'
                '${monthValue.month.toString().padLeft(2, '0')}',
      'calendarDays': <String, int>{
        for (final MapEntry<DateTime, int> entry in calendarCounts.entries)
          _isoDay(entry.key): entry.value,
      },
      'updatedAt': DateTime.now().toUtc().millisecondsSinceEpoch,
    };
  }
}

Map<String, dynamic> _decodeMap(String? raw) {
  if (raw == null || raw.isEmpty) {
    return <String, dynamic>{};
  }
  try {
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map<Object?, Object?>) {
      return decoded.map(
        (Object? key, Object? value) =>
            MapEntry<String, dynamic>('$key', value),
      );
    }
  } on FormatException {
    return <String, dynamic>{};
  }
  return <String, dynamic>{};
}

DateTime _date(Object? value) {
  final int millis = (value as num?)?.toInt() ?? 0;
  return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
}

String? _clean(String? value) {
  final String trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

String _isoDay(DateTime day) {
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
