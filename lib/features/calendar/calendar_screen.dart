import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/note_card.dart';
import 'calendar_providers.dart';

enum _CalendarMode { month, week }

/// S-35 Calendar: month/week grid, note dots, selected-day list, and a
/// one-tap note for the chosen date.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.initialDate});

  /// Selected by the calendar widget (`mynotes://calendar?date=yyyy-MM-dd`).
  final DateTime? initialDate;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDay;
  _CalendarMode _mode = _CalendarMode.month;

  @override
  void initState() {
    super.initState();
    final DateTime now = widget.initialDate ?? DateTime.now();
    _visibleMonth = calendarMonthKey(now);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  DateTime get _monthKey => calendarMonthKey(_visibleMonth);

  void _shift(int direction) {
    if (_mode == _CalendarMode.month) {
      final DateTime next = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + direction,
        1,
      );
      setState(() {
        _visibleMonth = calendarMonthKey(next);
        if (_selectedDay.year != next.year ||
            _selectedDay.month != next.month) {
          _selectedDay = next;
        }
      });
    } else {
      final DateTime next = _selectedDay.add(Duration(days: 7 * direction));
      setState(() {
        _selectedDay = next;
        _visibleMonth = calendarMonthKey(next);
      });
    }
  }

  void _today() {
    final DateTime now = DateTime.now();
    setState(() {
      _selectedDay = DateTime(now.year, now.month, now.day);
      _visibleMonth = calendarMonthKey(now);
    });
  }

  void _selectDay(DateTime day) {
    setState(() {
      _selectedDay = DateTime(day.year, day.month, day.day);
      if (_mode == _CalendarMode.month &&
          (day.month != _visibleMonth.month ||
              day.year != _visibleMonth.year)) {
        _visibleMonth = calendarMonthKey(day);
      }
    });
  }

  Future<void> _createNote() async {
    final DateTime createdAt = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
      12,
    );
    await context.push(
      '/editor/new?type=text&createdAt=${createdAt.millisecondsSinceEpoch}',
    );
    if (!mounted) {
      return;
    }
    ref.invalidate(calendarCountsProvider(_monthKey));
    ref.invalidate(calendarDayNotesProvider(_selectedDay));
  }

  Future<void> _openNote(NoteSummary note) async {
    await context.push('/note/${note.id}');
    if (!mounted) {
      return;
    }
    ref.invalidate(calendarDayNotesProvider(_selectedDay));
    ref.invalidate(calendarCountsProvider(_monthKey));
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AsyncValue<Map<DateTime, int>> countsAsync = ref.watch(
      calendarCountsProvider(_monthKey),
    );
    final AsyncValue<List<NoteSummary>> notesAsync = ref.watch(
      calendarDayNotesProvider(_selectedDay),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Reminders',
            onPressed: () => context.push('/reminders'),
            icon: const Icon(Icons.alarm_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNote,
        icon: const Icon(Icons.note_add_rounded),
        label: const Text('New note'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          120,
        ),
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                tooltip: _mode == _CalendarMode.month
                    ? 'Previous month'
                    : 'Previous week',
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM().format(_visibleMonth),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
                ),
              ),
              IconButton(
                tooltip: _mode == _CalendarMode.month
                    ? 'Next month'
                    : 'Next week',
                onPressed: () => _shift(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              TextButton(
                onPressed: _today,
                child: Text(
                  _mode == _CalendarMode.month ? 'Today' : 'This week',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<_CalendarMode>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<_CalendarMode>>[
                ButtonSegment<_CalendarMode>(
                  value: _CalendarMode.month,
                  label: Text('Month'),
                ),
                ButtonSegment<_CalendarMode>(
                  value: _CalendarMode.week,
                  label: Text('Week'),
                ),
              ],
              selected: <_CalendarMode>{_mode},
              onSelectionChanged: (Set<_CalendarMode> value) {
                setState(() {
                  _mode = value.first;
                  _visibleMonth = calendarMonthKey(_selectedDay);
                });
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          countsAsync.when(
            loading: () => const SizedBox(
              height: 320,
              child: LoadingState(message: 'Building your calendar…'),
            ),
            error: (Object error, StackTrace stackTrace) => SizedBox(
              height: 260,
              child: ErrorState(
                message: 'The calendar could not be loaded.',
                onRetry: () =>
                    ref.invalidate(calendarCountsProvider(_monthKey)),
              ),
            ),
            data: (Map<DateTime, int> counts) => _CalendarGrid(
              mode: _mode,
              visibleMonth: _visibleMonth,
              selectedDay: _selectedDay,
              counts: counts,
              onSelect: _selectDay,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  DateFormat.yMMMMEEEEd().format(_selectedDay),
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: colors.textPrimary),
                ),
              ),
              notesAsync.maybeWhen(
                data: (List<NoteSummary> notes) => Text(
                  '${notes.length} ${notes.length == 1 ? 'note' : 'notes'}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 0,
                  ),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          notesAsync.when(
            loading: () => const SizedBox(height: 160, child: LoadingState()),
            error: (Object error, StackTrace stackTrace) => SizedBox(
              height: 200,
              child: ErrorState(
                message: 'Notes for this day could not be loaded.',
                onRetry: () =>
                    ref.invalidate(calendarDayNotesProvider(_selectedDay)),
              ),
            ),
            data: (List<NoteSummary> notes) {
              if (notes.isEmpty) {
                return EmptyState(
                  icon: Icons.event_note_rounded,
                  title: 'Nothing on this day',
                  message:
                      'Create a note for ${DateFormat.MMMEd().format(_selectedDay)} '
                      'and it will appear here and in the main list.',
                  compact: true,
                  action: OutlinedButton.icon(
                    onPressed: _createNote,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Create a note'),
                  ),
                );
              }
              return Column(
                children: <Widget>[
                  for (final NoteSummary note in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: NoteCard(note: note, onTap: () => _openNote(note)),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.mode,
    required this.visibleMonth,
    required this.selectedDay,
    required this.counts,
    required this.onSelect,
  });

  final _CalendarMode mode;
  final DateTime visibleMonth;
  final DateTime selectedDay;
  final Map<DateTime, int> counts;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final DateTime first = mode == _CalendarMode.month
        ? DateTime(visibleMonth.year, visibleMonth.month, 1)
        : calendarWeekStart(selectedDay);
    final int days = mode == _CalendarMode.month ? 42 : 7;
    final DateTime gridStart = mode == _CalendarMode.month
        ? calendarWeekStart(first)
        : first;
    final DateTime today = DateTime.now();
    final DateTime todayDay = DateTime(today.year, today.month, today.day);
    final List<DateTime> weekdays = <DateTime>[
      for (int i = 0; i < 7; i++) DateTime(2024, 1, 1).add(Duration(days: i)),
    ];

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (final DateTime weekday in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat.E().format(weekday).substring(0, 1),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textTertiary,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: days,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: mode == _CalendarMode.month ? 58 : 62,
          ),
          itemBuilder: (BuildContext context, int index) {
            final DateTime day = gridStart.add(Duration(days: index));
            final DateTime key = DateTime(day.year, day.month, day.day);
            final int count = counts[key] ?? 0;
            final bool selected = key == selectedDay;
            final bool isToday = key == todayDay;
            final bool outsideMonth =
                mode == _CalendarMode.month && day.month != visibleMonth.month;
            return _CalendarDay(
              day: day,
              count: count,
              selected: selected,
              today: isToday,
              outsideMonth: outsideMonth,
              onTap: () => onSelect(day),
            );
          },
        ),
      ],
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.day,
    required this.count,
    required this.selected,
    required this.today,
    required this.outsideMonth,
    required this.onTap,
  });

  final DateTime day;
  final int count;
  final bool selected;
  final bool today;
  final bool outsideMonth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Color textColor = selected
        ? colors.onPrimary
        : outsideMonth
        ? colors.textHint
        : colors.textPrimary;
    return Semantics(
      label:
          '${DateFormat.yMMMMd().format(day)}, '
          '$count ${count == 1 ? 'note' : 'notes'}',
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? colors.primary : Colors.transparent,
                shape: BoxShape.circle,
                border: today && !selected
                    ? Border.all(color: colors.primary, width: 1.5)
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < (count > 3 ? 3 : count); i++)
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? colors.onPrimary
                            : outsideMonth
                            ? colors.textHint
                            : colors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
