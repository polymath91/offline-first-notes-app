import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/database/models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';

Future<void> showImagePreview(
  BuildContext context, {
  required String path,
  String? title,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title ?? 'Image',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(dialogContext).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 6,
                child: Image.file(
                  File(path),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(AppSpacing.xxl),
                    child: Text('The image could not be opened.'),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class AttachmentTile extends StatelessWidget {
  const AttachmentTile({
    super.key,
    required this.attachment,
    required this.path,
    this.onTap,
    this.onDelete,
    this.compact = false,
  });

  final Attachment attachment;
  final String path;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final ({IconData icon, String label, Color color}) kind =
        switch (attachment.kind) {
          'image' => (
            icon: Icons.image_outlined,
            label: 'Image',
            color: colors.primary,
          ),
          'audio' => (
            icon: Icons.graphic_eq_rounded,
            label: 'Audio',
            color: colors.success,
          ),
          'drawing' => (
            icon: Icons.brush_rounded,
            label: 'Drawing',
            color: colors.gold,
          ),
          'pdf' => (
            icon: Icons.picture_as_pdf_outlined,
            label: 'PDF',
            color: colors.danger,
          ),
          _ => (
            icon: Icons.insert_drive_file_outlined,
            label: 'File',
            color: colors.textSecondary,
          ),
        };

    final Widget leading = attachment.isImage && path.isNotEmpty
        ? ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(path),
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  _KindIcon(icon: kind.icon, color: kind.color),
            ),
          )
        : _KindIcon(icon: kind.icon, color: kind.color);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        child: Row(
          children: <Widget>[
            leading,
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    attachment.name ?? kind.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    <String>[
                      kind.label,
                      if (attachment.byteSize != null)
                        _formatBytes(attachment.byteSize!),
                      if (attachment.durationMs != null)
                        _formatDuration(attachment.durationMs!),
                    ].join(' · '),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textTertiary,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Remove attachment',
                onPressed: onDelete,
                icon: const Icon(Icons.close_rounded, size: 18),
                visualDensity: VisualDensity.compact,
              )
            else if (!compact)
              Icon(Icons.chevron_right_rounded, color: colors.textHint),
          ],
        ),
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String _formatDuration(int millis) {
    final int seconds = millis ~/ 1000;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}

class AttachmentStrip extends StatelessWidget {
  const AttachmentStrip({
    super.key,
    required this.attachments,
    required this.pathFor,
    required this.onOpen,
    this.onDelete,
    this.scrollable = true,
  });

  final List<Attachment> attachments;
  final String Function(Attachment attachment) pathFor;
  final void Function(Attachment attachment) onOpen;
  final void Function(Attachment attachment)? onDelete;

  /// When false, the strip lays out as a non-scrolling column. Used by the
  /// reader which already scrolls its body.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) {
      return const SizedBox.shrink();
    }
    if (!scrollable) {
      return Column(
        children: <Widget>[
          for (final Attachment attachment in attachments)
            AttachmentTile(
              attachment: attachment,
              path: pathFor(attachment),
              onTap: () => onOpen(attachment),
              onDelete: onDelete == null ? null : () => onDelete!(attachment),
            ),
        ],
      );
    }
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: attachments.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final Attachment attachment = attachments[index];
          return Container(
            width: 220,
            decoration: BoxDecoration(
              color: context.colors.surfaceLow,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: context.colors.outlineVariant),
            ),
            child: AttachmentTile(
              attachment: attachment,
              path: pathFor(attachment),
              onTap: () => onOpen(attachment),
              onDelete: onDelete == null ? null : () => onDelete!(attachment),
              compact: true,
            ),
          );
        },
      ),
    );
  }
}

class _KindIcon extends StatelessWidget {
  const _KindIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}
