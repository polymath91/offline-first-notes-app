import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/models.dart';
import '../security/lock_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/dates.dart';
import '../../features/capture/catalog/catalog_models.dart';
import '../../features/capture/catalog/note_background_catalog.dart';
import 'category_dot.dart';

/// Unified note preview card for list and grid compositions.
///
/// [compact] is used by the tablet grid; it limits preview lines so cards fit a
/// fixed grid extent without overflow at 200% text. Long-press starts batch
/// selection (S-19).
class NoteCard extends ConsumerWidget {
  const NoteCard({
    super.key,
    required this.note,
    this.onTap,
    this.onLongPress,
    this.compact = false,
    this.selected = false,
    this.showTags = true,
  });

  final NoteSummary note;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool compact;
  final bool selected;
  final bool showTags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<int> unlocked = ref.watch(unlockedNoteIdsProvider);
    final bool redacted = note.locked && !unlocked.contains(note.id);
    final AppColors colors = context.colors;
    final TextTheme text = Theme.of(context).textTheme;
    final NoteBackground? paper = NoteBackgroundCatalog.byId(note.backgroundId);
    final bool darkPaper =
        paper != null && paper.startColor.computeLuminance() < 0.42;
    final Color primaryText = darkPaper ? Colors.white : colors.textPrimary;
    final Color secondaryText = darkPaper
        ? const Color(0xCCFFFFFF)
        : colors.textTertiary;
    final Color hintText = darkPaper
        ? const Color(0x99FFFFFF)
        : colors.textHint;
    final String preview = redacted
        ? 'Unlock to read this note'
        : note.plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    final String title = redacted ? 'Locked note' : note.displayTitle;
    final String semanticsLabel = <String>[
      title,
      if (preview.isNotEmpty) preview,
      if (note.categoryName != null) note.categoryName!,
      if (note.pinned) 'Pinned',
      if (note.favorite) 'Favorite',
      if (note.archived) 'Archived',
      formatNoteTimestamp(note.updatedAt),
    ].join('. ');

    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticsLabel,
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: Card(
        color: selected ? colors.accentTintStrong : null,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: paper?.gradient),
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (selected)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                        )
                      else if (note.categoryColor != null) ...<Widget>[
                        CategoryDot(color: note.categoryColor!, size: 8),
                        const SizedBox(width: 6),
                      ],
                      if (note.categoryName != null)
                        Flexible(
                          child: Text(
                            note.categoryName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: secondaryText,
                              letterSpacing: 0,
                            ),
                          ),
                        )
                      else
                        Text(
                          note.type == NoteType.checklist
                              ? 'Checklist'
                              : 'Note',
                          style: text.labelSmall?.copyWith(
                            color: secondaryText,
                            letterSpacing: 0,
                          ),
                        ),
                      const Spacer(),
                      if (note.pinned)
                        Icon(
                          Icons.push_pin_rounded,
                          size: 14,
                          color: colors.primary,
                        ),
                      if (note.locked)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.lock_rounded,
                            size: 14,
                            color: secondaryText,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      color: primaryText,
                      height: 1.3,
                    ),
                  ),
                  if (preview.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      preview,
                      maxLines: compact ? 2 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: secondaryText,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (showTags &&
                      note.tags.isNotEmpty &&
                      !compact &&
                      !redacted) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: <Widget>[
                        for (final String tag in note.tags.take(3))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: darkPaper
                                  ? const Color(0x33FFFFFF)
                                  : colors.accentTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '#$tag',
                              style: text.labelSmall?.copyWith(
                                color: darkPaper
                                    ? Colors.white
                                    : colors.primary,
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: <Widget>[
                      if (note.hasChecklist) ...<Widget>[
                        Icon(
                          Icons.checklist_rounded,
                          size: 15,
                          color: hintText,
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (note.hasAttachments) ...<Widget>[
                        Icon(
                          Icons.attach_file_rounded,
                          size: 14,
                          color: hintText,
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (note.archived) ...<Widget>[
                        Icon(Icons.archive_outlined, size: 14, color: hintText),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        formatNoteTimestamp(note.updatedAt),
                        style: text.labelSmall?.copyWith(
                          color: hintText,
                          letterSpacing: 0,
                        ),
                      ),
                      const Spacer(),
                      if (note.favorite)
                        Icon(Icons.star_rounded, size: 15, color: colors.gold),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
