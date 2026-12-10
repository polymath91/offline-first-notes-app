import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import 'widget_models.dart';
import 'widget_style_catalog.dart';

/// A faithful, live preview of a home-screen widget. The same design is used in
/// family cards, style thumbnails, and the customizer, so a style never looks
/// different from what the user will place on their home screen.
class WidgetPreview extends StatelessWidget {
  const WidgetPreview({
    super.key,
    required this.family,
    required this.style,
    required this.config,
    required this.data,
    this.showShadow = true,
  });

  final WidgetFamily family;
  final WidgetStyle style;
  final WidgetConfig config;
  final WidgetPreviewData data;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final WidgetStyle effective = style.family == family
        ? style
        : WidgetStyleCatalog.defaultStyle(family);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double designWidth = 320;
        final double designHeight = designWidth / family.aspectRatio;
        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: designWidth,
            height: designHeight,
            child: _WidgetSurface(
              family: family,
              style: effective,
              config: config,
              data: data,
              showShadow: showShadow,
            ),
          ),
        );
      },
    );
  }
}

class _WidgetSurface extends StatelessWidget {
  const _WidgetSurface({
    required this.family,
    required this.style,
    required this.config,
    required this.data,
    required this.showShadow,
  });

  final WidgetFamily family;
  final WidgetStyle style;
  final WidgetConfig config;
  final WidgetPreviewData data;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final _WidgetPalette palette = _WidgetPalette.of(
      context,
      config,
      data,
      style,
    );
    final BorderRadius radius = BorderRadius.circular(style.radius);
    final EdgeInsets padding = family == WidgetFamily.shortcut
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : EdgeInsets.all(style.dense ? 12 : 16);

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        if (style.layout == WidgetStyleLayout.noteStacked)
          Positioned(
            left: 7,
            top: 7,
            right: -7,
            bottom: -7,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.pattern.withValues(alpha: 0.55),
                borderRadius: radius,
                border: Border.all(color: palette.border),
              ),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.background,
              borderRadius: radius,
              border: style.showFrame
                  ? Border.all(color: palette.border, width: 1)
                  : null,
              boxShadow: showShadow && style.showShadow
                  ? <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ]
                  : null,
            ),
          ),
        ),
        if (config.background != WidgetBackground.none ||
            style.pattern != WidgetPattern.none)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: radius,
              child: CustomPaint(
                painter: _WidgetPatternPainter(
                  pattern: style.pattern,
                  background: config.background,
                  color: palette.pattern,
                  accent: palette.accent,
                ),
              ),
            ),
          ),
        if (style.accentBar)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(style.radius),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: ClipRRect(
            borderRadius: radius,
            child: Padding(
              padding: padding,
              child: switch (family) {
                WidgetFamily.note => _NoteContent(
                  style: style,
                  config: config,
                  data: data,
                  palette: palette,
                ),
                WidgetFamily.category => _CategoryContent(
                  style: style,
                  config: config,
                  data: data,
                  palette: palette,
                ),
                WidgetFamily.calendarMonth => _CalendarContent(
                  style: style,
                  config: config,
                  data: data,
                  palette: palette,
                  week: false,
                ),
                WidgetFamily.calendarWeek => _CalendarContent(
                  style: style,
                  config: config,
                  data: data,
                  palette: palette,
                  week: true,
                ),
                WidgetFamily.shortcut => _ShortcutContent(
                  style: style,
                  config: config,
                  palette: palette,
                ),
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _NoteContent extends StatelessWidget {
  const _NoteContent({
    required this.style,
    required this.config,
    required this.data,
    required this.palette,
  });

  final WidgetStyle style;
  final WidgetConfig config;
  final WidgetPreviewData data;
  final _WidgetPalette palette;

  @override
  Widget build(BuildContext context) {
    final double scale = config.fontScale.scale;
    final CrossAxisAlignment alignment = switch (config.alignment) {
      WidgetAlignmentOption.center => CrossAxisAlignment.center,
      WidgetAlignmentOption.end => CrossAxisAlignment.end,
      WidgetAlignmentOption.start => CrossAxisAlignment.start,
    };
    final TextAlign textAlign = config.alignment.textAlign;

    final Widget text = Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.max,
      children: <Widget>[
        Text(
          style.uppercaseTitle ? data.title.toUpperCase() : data.title,
          textAlign: textAlign,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: palette.foreground,
            fontSize: 17 * scale,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: style.uppercaseTitle ? 0.7 : 0,
          ),
        ),
        if (data.subtitle.isNotEmpty) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            data.subtitle,
            textAlign: textAlign,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.muted,
              fontSize: 10.5 * scale,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (config.noteContent == WidgetNoteContent.checklist &&
            data.checklist.isNotEmpty)
          Expanded(
            child: _Checklist(
              items: data.checklist.take(5).toList(growable: false),
              scale: scale,
              palette: palette,
            ),
          )
        else
          Expanded(
            child: Text(
              data.body,
              textAlign: textAlign,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.muted,
                fontSize: 12 * scale,
                height: 1.4,
              ),
            ),
          ),
      ],
    );

    if (!config.imagePosition.hasImage) {
      return text;
    }

    final Widget image = _ImageBlock(
      path: data.imagePath,
      palette: palette,
      radius: style.radius * 0.6,
    );

    switch (style.layout) {
      case WidgetStyleLayout.noteHorizontal:
        return Row(
          children: <Widget>[
            Expanded(child: text),
            const SizedBox(width: 12),
            SizedBox(width: 92, height: 88, child: image),
          ],
        );
      case WidgetStyleLayout.notePolaroid:
        return Column(
          children: <Widget>[
            Expanded(flex: 3, child: image),
            const SizedBox(height: 8),
            Expanded(flex: 2, child: text),
          ],
        );
      case WidgetStyleLayout.noteSticky:
      case WidgetStyleLayout.noteLined:
      case WidgetStyleLayout.noteTape:
      case WidgetStyleLayout.noteFold:
      case WidgetStyleLayout.noteBubble:
      case WidgetStyleLayout.noteStacked:
      case WidgetStyleLayout.noteBanner:
      case WidgetStyleLayout.noteClassic:
      case WidgetStyleLayout.noteMinimal:
      case WidgetStyleLayout.noteVertical:
        break;
      default:
        break;
    }

    if (config.imagePosition.isTop) {
      return Column(
        children: <Widget>[
          SizedBox(height: 62, width: double.infinity, child: image),
          const SizedBox(height: 10),
          Expanded(child: text),
        ],
      );
    }
    if (config.imagePosition.isBottom) {
      return Column(
        children: <Widget>[
          Expanded(child: text),
          const SizedBox(height: 10),
          SizedBox(height: 54, width: double.infinity, child: image),
        ],
      );
    }
    if (config.imagePosition.isLeft) {
      return Row(
        children: <Widget>[
          SizedBox(width: 84, height: 88, child: image),
          const SizedBox(width: 10),
          Expanded(child: text),
        ],
      );
    }
    if (config.imagePosition.isRight) {
      return Row(
        children: <Widget>[
          Expanded(child: text),
          const SizedBox(width: 10),
          SizedBox(width: 84, height: 88, child: image),
        ],
      );
    }
    return Stack(
      children: <Widget>[
        text,
        Align(
          alignment: config.imagePosition.alignment,
          child: SizedBox(
            width: 104,
            height: 104,
            child: Opacity(opacity: 0.92, child: image),
          ),
        ),
      ],
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({
    required this.items,
    required this.scale,
    required this.palette,
  });

  final List<WidgetChecklistLine> items;
  final double scale;
  final _WidgetPalette palette;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final WidgetChecklistLine item = items[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  item.checked
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 12 * scale,
                  color: item.checked ? palette.accent : palette.muted,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  item.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: item.checked ? palette.muted : palette.foreground,
                    fontSize: 10.5 * scale,
                    height: 1.3,
                    decoration: item.checked
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryContent extends StatelessWidget {
  const _CategoryContent({
    required this.style,
    required this.config,
    required this.data,
    required this.palette,
  });

  final WidgetStyle style;
  final WidgetConfig config;
  final WidgetPreviewData data;
  final _WidgetPalette palette;

  @override
  Widget build(BuildContext context) {
    final double scale = config.fontScale.scale;
    final bool showDot = style.layout != WidgetStyleLayout.categoryMinimal;
    final bool cards = style.layout == WidgetStyleLayout.categoryCards;
    final bool dots = style.layout == WidgetStyleLayout.categoryDots;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (showDot) ...<Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: palette.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                style.uppercaseTitle ? data.title.toUpperCase() : data.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.foreground,
                  fontSize: 15.5 * scale,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              data.subtitle,
              style: TextStyle(
                color: palette.muted,
                fontSize: 9.5 * scale,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: data.notes.isEmpty
              ? Center(
                  child: Text(
                    'No notes yet',
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 11 * scale,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: data.notes.take(4).length,
                  separatorBuilder: (BuildContext context, int index) =>
                      SizedBox(height: style.dense ? 3 : 5),
                  itemBuilder: (BuildContext context, int index) {
                    final WidgetNoteLine note = data.notes[index];
                    final Widget row = Row(
                      children: <Widget>[
                        if (dots) ...<Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: palette.accent.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                note.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.foreground,
                                  fontSize: 11 * scale,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (note.subtitle.isNotEmpty)
                                Text(
                                  note.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: 8.5 * scale,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                    if (!cards) {
                      return row;
                    }
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: palette.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: row,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CalendarContent extends StatelessWidget {
  const _CalendarContent({
    required this.style,
    required this.config,
    required this.data,
    required this.palette,
    required this.week,
  });

  final WidgetStyle style;
  final WidgetConfig config;
  final WidgetPreviewData data;
  final _WidgetPalette palette;
  final bool week;

  @override
  Widget build(BuildContext context) {
    final double scale = config.fontScale.scale;
    final DateTime today = data.today ?? DateTime.now();
    final DateTime month = data.month ?? DateTime(today.year, today.month);
    final String title = week ? 'This week' : DateFormat.yMMMM().format(month);
    final bool agenda = style.layout == WidgetStyleLayout.calendarAgenda;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                style.uppercaseTitle ? title.toUpperCase() : title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.foreground,
                  fontSize: 14.5 * scale,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Text(
                  'Today',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 8.5 * scale,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (agenda)
          Expanded(
            child: _Agenda(data: data, scale: scale, palette: palette),
          )
        else ...<Widget>[
          _Weekdays(scale: scale, palette: palette),
          const SizedBox(height: 2),
          Expanded(
            child: week
                ? _WeekRow(
                    today: today,
                    data: data,
                    scale: scale,
                    palette: palette,
                    style: style,
                  )
                : _MonthGrid(
                    month: month,
                    today: today,
                    data: data,
                    scale: scale,
                    palette: palette,
                    style: style,
                  ),
          ),
        ],
      ],
    );
  }
}

class _Weekdays extends StatelessWidget {
  const _Weekdays({required this.scale, required this.palette});

  final double scale;
  final _WidgetPalette palette;

  @override
  Widget build(BuildContext context) {
    const List<String> labels = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: <Widget>[
        for (final String label in labels)
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.muted,
                fontSize: 8.5 * scale,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.data,
    required this.scale,
    required this.palette,
    required this.style,
  });

  final DateTime month;
  final DateTime today;
  final WidgetPreviewData data;
  final double scale;
  final _WidgetPalette palette;
  final WidgetStyle style;

  @override
  Widget build(BuildContext context) {
    final DateTime first = DateTime(month.year, month.month, 1);
    final DateTime start = first.subtract(Duration(days: first.weekday - 1));
    return Column(
      children: <Widget>[
        for (int row = 0; row < 6; row++)
          Expanded(
            child: Row(
              children: <Widget>[
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: _CalendarCell(
                      day: start.add(Duration(days: row * 7 + col)),
                      month: month,
                      today: today,
                      count:
                          data.calendarCounts[DateTime(
                            start.add(Duration(days: row * 7 + col)).year,
                            start.add(Duration(days: row * 7 + col)).month,
                            start.add(Duration(days: row * 7 + col)).day,
                          )] ??
                          0,
                      scale: scale,
                      palette: palette,
                      dotsOnly: style.layout == WidgetStyleLayout.calendarDots,
                      compact:
                          style.layout == WidgetStyleLayout.calendarMinimal,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CalendarCell extends StatelessWidget {
  const _CalendarCell({
    required this.day,
    required this.month,
    required this.today,
    required this.count,
    required this.scale,
    required this.palette,
    required this.dotsOnly,
    required this.compact,
  });

  final DateTime day;
  final DateTime month;
  final DateTime today;
  final int count;
  final double scale;
  final _WidgetPalette palette;
  final bool dotsOnly;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool inMonth = day.month == month.month && day.year == month.year;
    final bool isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;
    return Center(
      child: Container(
        width: 27,
        height: 27,
        decoration: isToday
            ? BoxDecoration(color: palette.accent, shape: BoxShape.circle)
            : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              '${day.day}',
              style: TextStyle(
                color: isToday
                    ? palette.onAccent
                    : inMonth
                    ? palette.foreground
                    : palette.muted.withValues(alpha: 0.35),
                fontSize: (compact ? 8.5 : 9.5) * scale,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                height: 1,
              ),
            ),
            if (count > 0 && !dotsOnly)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(
                    color: isToday ? palette.onAccent : palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              )
            else if (count > 0 && dotsOnly)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isToday ? palette.onAccent : palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.today,
    required this.data,
    required this.scale,
    required this.palette,
    required this.style,
  });

  final DateTime today;
  final WidgetPreviewData data;
  final double scale;
  final _WidgetPalette palette;
  final WidgetStyle style;

  @override
  Widget build(BuildContext context) {
    final DateTime start = today.subtract(Duration(days: today.weekday - 1));
    return Row(
      children: <Widget>[
        for (int index = 0; index < 7; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: _WeekDay(
                day: start.add(Duration(days: index)),
                today: today,
                count:
                    data.calendarCounts[DateTime(
                      start.add(Duration(days: index)).year,
                      start.add(Duration(days: index)).month,
                      start.add(Duration(days: index)).day,
                    )] ??
                    0,
                scale: scale,
                palette: palette,
                cards:
                    style.layout == WidgetStyleLayout.calendarGrid ||
                    style.layout == WidgetStyleLayout.calendarDots,
              ),
            ),
          ),
      ],
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.day,
    required this.today,
    required this.count,
    required this.scale,
    required this.palette,
    required this.cards,
  });

  final DateTime day;
  final DateTime today;
  final int count;
  final double scale;
  final _WidgetPalette palette;
  final bool cards;

  @override
  Widget build(BuildContext context) {
    final bool isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;
    final Widget content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          '${day.day}',
          style: TextStyle(
            color: isToday ? palette.onAccent : palette.foreground,
            fontSize: 12 * scale,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: count > 0
                ? (isToday ? palette.onAccent : palette.accent)
                : palette.muted.withValues(alpha: 0.25),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: isToday
            ? palette.accent
            : cards
            ? palette.card
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: cards && !isToday
            ? Border.all(color: palette.border.withValues(alpha: 0.7))
            : null,
      ),
      child: content,
    );
  }
}

class _Agenda extends StatelessWidget {
  const _Agenda({
    required this.data,
    required this.scale,
    required this.palette,
  });

  final WidgetPreviewData data;
  final double scale;
  final _WidgetPalette palette;

  @override
  Widget build(BuildContext context) {
    final List<MapEntry<DateTime, int>> entries =
        data.calendarCounts.entries
            .where((MapEntry<DateTime, int> entry) => entry.value > 0)
            .toList(growable: false)
          ..sort(
            (MapEntry<DateTime, int> a, MapEntry<DateTime, int> b) =>
                a.key.compareTo(b.key),
          );
    if (entries.isEmpty) {
      return Center(
        child: Text(
          'No dated notes yet',
          style: TextStyle(color: palette.muted, fontSize: 10 * scale),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.take(4).length,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: 5),
      itemBuilder: (BuildContext context, int index) {
        final MapEntry<DateTime, int> entry = entries[index];
        return Row(
          children: <Widget>[
            SizedBox(
              width: 46,
              child: Text(
                DateFormat.MMMd().format(entry.key),
                style: TextStyle(
                  color: palette.foreground,
                  fontSize: 9.5 * scale,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Container(
                height: 2,
                color: palette.accent.withValues(alpha: 0.18),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${entry.value}',
              style: TextStyle(
                color: palette.accent,
                fontSize: 9.5 * scale,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShortcutContent extends StatelessWidget {
  const _ShortcutContent({
    required this.style,
    required this.config,
    required this.palette,
  });

  final WidgetStyle style;
  final WidgetConfig config;
  final _WidgetPalette palette;

  @override
  Widget build(BuildContext context) {
    final double scale = config.fontScale.scale;
    final bool circles = style.layout == WidgetStyleLayout.shortcutCircles;
    final bool tiles = style.layout == WidgetStyleLayout.shortcutTiles;
    final bool minimal = style.layout == WidgetStyleLayout.shortcutMinimal;
    return Row(
      children: <Widget>[
        for (final WidgetShortcutAction action in WidgetShortcutAction.values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: minimal
                          ? Colors.transparent
                          : circles
                          ? palette.accent.withValues(alpha: 0.14)
                          : palette.card,
                      shape: circles ? BoxShape.circle : BoxShape.rectangle,
                      borderRadius: circles ? null : BorderRadius.circular(11),
                      border: tiles && !circles
                          ? Border.all(
                              color: palette.border.withValues(alpha: 0.9),
                            )
                          : null,
                    ),
                    child: Icon(
                      action.icon,
                      size: 17 * scale,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    action.shortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.foreground,
                      fontSize: 9 * scale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ImageBlock extends StatelessWidget {
  const _ImageBlock({
    required this.path,
    required this.palette,
    required this.radius,
  });

  final String? path;
  final _WidgetPalette palette;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final String? imagePath = path;
    final Widget placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            palette.accent.withValues(alpha: 0.30),
            palette.accent.withValues(alpha: 0.10),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.photo_outlined,
          color: palette.accent.withValues(alpha: 0.8),
          size: 22,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: imagePath == null || imagePath.isEmpty
          ? placeholder
          : Image.file(
              File(imagePath),
              fit: BoxFit.cover,
              errorBuilder:
                  (
                    BuildContext context,
                    Object error,
                    StackTrace? stackTrace,
                  ) => placeholder,
            ),
    );
  }
}

class _WidgetPatternPainter extends CustomPainter {
  const _WidgetPatternPainter({
    required this.pattern,
    required this.background,
    required this.color,
    required this.accent,
  });

  final WidgetPattern pattern;
  final WidgetBackground background;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (background == WidgetBackground.photo) {
      final Paint wash = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent.withValues(alpha: 0.10),
            Colors.transparent,
            accent.withValues(alpha: 0.06),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, wash);
    }
    final bool lines =
        pattern == WidgetPattern.lines || background == WidgetBackground.lines;
    final bool dots =
        pattern == WidgetPattern.dots || background == WidgetBackground.dots;
    final bool grid =
        pattern == WidgetPattern.grid || background == WidgetBackground.grid;
    final Paint ink = Paint()
      ..color = color
      ..strokeWidth = 1;

    if (lines) {
      for (double y = 20; y < size.height; y += 16) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), ink);
      }
    }
    if (dots) {
      for (double y = 14; y < size.height; y += 16) {
        for (double x = 14; x < size.width; x += 16) {
          canvas.drawCircle(Offset(x, y), 1.1, ink);
        }
      }
    }
    if (grid) {
      for (double y = 16; y < size.height; y += 16) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), ink);
      }
      for (double x = 16; x < size.width; x += 16) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), ink);
      }
    }
    if (pattern == WidgetPattern.tape) {
      final Paint tape = Paint()..color = accent.withValues(alpha: 0.16);
      final Rect rect = Rect.fromCenter(
        center: Offset(size.width / 2, 14),
        width: 78,
        height: 18,
      );
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(-0.04);
      canvas.translate(-rect.center.dx, -rect.center.dy);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        tape,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_WidgetPatternPainter oldDelegate) {
    return oldDelegate.pattern != pattern ||
        oldDelegate.background != background ||
        oldDelegate.color != color ||
        oldDelegate.accent != accent;
  }
}

class _WidgetPalette {
  const _WidgetPalette({
    required this.background,
    required this.card,
    required this.foreground,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.border,
    required this.pattern,
  });

  factory _WidgetPalette.of(
    BuildContext context,
    WidgetConfig config,
    WidgetPreviewData data,
    WidgetStyle style,
  ) {
    final AppColors colors = context.colors;
    final bool dark =
        config.theme == WidgetTheme.dark ||
        (config.theme == WidgetTheme.system && context.isDark);
    final Color categoryColor =
        _hexColor(data.categoryColorHex) ?? colors.primary;
    Color background = switch (config.theme) {
      WidgetTheme.system => dark ? colors.darkSurface : colors.card,
      WidgetTheme.paper => colors.paper,
      WidgetTheme.white => colors.card,
      WidgetTheme.dark => colors.darkSurface,
      WidgetTheme.sky => Color.alphaBlend(
        colors.primary.withValues(alpha: 0.10),
        colors.card,
      ),
      WidgetTheme.category => Color.alphaBlend(
        categoryColor.withValues(alpha: 0.16),
        dark ? colors.darkSurface : colors.card,
      ),
    };
    if (style.tintHex != null) {
      background = Color.alphaBlend(
        _hexColor(style.tintHex)!.withValues(alpha: dark ? 0.28 : 0.42),
        dark ? colors.darkSurface : colors.card,
      );
    }
    final Color foreground = dark ? colors.darkTextPrimary : colors.ink;
    final Color muted = dark ? colors.darkTextSecondary : colors.textSecondary;
    final Color accent = dark ? colors.primary : categoryColor;
    return _WidgetPalette(
      background: background,
      card: dark ? colors.darkSurfaceAlt : Colors.white,
      foreground: foreground,
      muted: muted,
      accent: accent,
      onAccent: Colors.white,
      border: dark ? colors.darkDivider : colors.outline,
      pattern: foreground.withValues(alpha: 0.055),
    );
  }

  final Color background;
  final Color card;
  final Color foreground;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color border;
  final Color pattern;
}

Color? _hexColor(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }
  final String hex = value.replaceFirst('#', '');
  final int? parsed = int.tryParse(hex, radix: 16);
  if (parsed == null) {
    return null;
  }
  return Color(0xFF000000 | parsed);
}
