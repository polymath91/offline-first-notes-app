import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/security/lock_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_sheet.dart';
import '../locks/lock_flows.dart';
import 'export_providers.dart';
import 'note_export_service.dart';

/// S-51 Export and share flow for a single note.
Future<void> showNoteExportSheet({
  required BuildContext context,
  required WidgetRef ref,
  required Note note,
}) async {
  if (note.locked) {
    final Set<int> unlocked = ref.read(unlockedNoteIdsProvider);
    if (!unlocked.contains(note.id)) {
      final bool ok = await unlockNoteForSession(context, ref, note.id);
      if (!ok || !context.mounted) {
        return;
      }
    }
  }
  await showAppSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _ExportSheet(note: note);
    },
  );
}

class _ExportSheet extends ConsumerStatefulWidget {
  const _ExportSheet({required this.note});

  final Note note;

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  String? _busy;

  Future<void> _run(
    String label,
    Future<void> Function(NoteExportService) action,
  ) async {
    if (_busy != null) {
      return;
    }
    setState(() => _busy = label);
    try {
      final NoteExportService service = await ref.read(
        noteExportServiceProvider.future,
      );
      await action(service);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Export & share',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.note.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
              ],
            ),
          ),
          if (_busy != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  LinearProgressIndicator(color: colors.primary),
                  const SizedBox(height: 6),
                  Text(
                    _busy!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          _ExportTile(
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF document',
            subtitle: 'A4 · images, headings, lists, page numbers',
            onTap: () => _run(
              'Preparing PDF',
              (NoteExportService service) => service.sharePdf(widget.note),
            ),
          ),
          _ExportTile(
            icon: Icons.print_outlined,
            title: 'Print note',
            subtitle: 'Open the system print dialog',
            onTap: () =>
                _run('Preparing print job', (NoteExportService service) async {
                  await service.print(widget.note);
                }),
          ),
          _ExportTile(
            icon: Icons.visibility_outlined,
            title: 'PDF preview',
            subtitle: 'Page thumbnails, paper size, rotate, share',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PdfPreviewScreen(note: widget.note),
                ),
              );
            },
          ),
          _ExportTile(
            icon: Icons.notes_rounded,
            title: 'Plain text',
            subtitle: 'Share the title and body as text',
            onTap: () => _run(
              'Sharing text',
              (NoteExportService service) => service.shareText(widget.note),
            ),
          ),
          if (widget.note.type == NoteType.checklist)
            _ExportTile(
              icon: Icons.checklist_rounded,
              title: 'Checklist',
              subtitle: '[x] and [ ] format, ready to paste anywhere',
              onTap: () => _run(
                'Sharing checklist',
                (NoteExportService service) => service.shareText(
                  widget.note,
                  markdown: true,
                  checklistOnly: true,
                ),
              ),
            ),
          _ExportTile(
            icon: Icons.image_outlined,
            title: 'Image card',
            subtitle: 'A shareable PNG of the note preview',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NoteImageExportScreen(note: widget.note),
                ),
              );
            },
          ),
          _ExportTile(
            icon: Icons.content_copy_rounded,
            title: 'Copy to clipboard',
            subtitle: 'Copy the title and formatted body',
            onTap: () => _run('Copying', (NoteExportService service) async {
              final ScaffoldMessengerState messenger = ScaffoldMessenger.of(
                context,
              );
              await service.copyText(widget.note);
              if (mounted) {
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Copied to clipboard')),
                  );
              }
            }),
          ),
        ],
      ),
    );
  }
}

class _ExportTile extends StatelessWidget {
  const _ExportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

/// S-52/S-53 PDF preview and print preview.
class PdfPreviewScreen extends ConsumerWidget {
  const PdfPreviewScreen({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('PDF preview')),
      body: FutureBuilder<NoteExportService>(
        future: ref.read(noteExportServiceProvider.future),
        builder: (BuildContext context, AsyncSnapshot<NoteExportService> snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final NoteExportService service = snap.data!;
          return PdfPreview(
            build: (PdfPageFormat format) =>
                service.buildPdf(note, format: format),
            pdfFileName: _safeFileName(note.displayTitle),
            allowPrinting: true,
            allowSharing: true,
            canChangePageFormat: true,
            canChangeOrientation: true,
            canDebug: false,
            onError: (BuildContext context, Object error) {
              return Center(
                child: Text(
                  'This note could not be rendered: $error',
                  textAlign: TextAlign.center,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

String _safeFileName(String value) {
  final String cleaned = value
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return cleaned.isEmpty ? 'MyNotes note' : cleaned;
}

/// Renders a note as a PNG card and opens the system share sheet (F-102).
class NoteImageExportScreen extends ConsumerStatefulWidget {
  const NoteImageExportScreen({super.key, required this.note});

  final Note note;

  @override
  ConsumerState<NoteImageExportScreen> createState() =>
      _NoteImageExportScreenState();
}

class _NoteImageExportScreenState extends ConsumerState<NoteImageExportScreen> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final RenderObject? object = _boundaryKey.currentContext
          ?.findRenderObject();
      if (object is! RenderRepaintBoundary) {
        throw StateError('The note card is not ready yet.');
      }
      final ui.Image image = await object.toImage(pixelRatio: 3);
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError('The image could not be encoded.');
      }
      final Uint8List bytes = data.buffer.asUint8List();
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.paths.exports.create(recursive: true);
      final String path =
          '${bootstrap.paths.exports.path}${Platform.pathSeparator}'
          'note_${widget.note.id}_${DateTime.now().millisecondsSinceEpoch}.png';
      final File file = File(path);
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          text: widget.note.displayTitle,
          subject: widget.note.displayTitle,
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image card'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Share PNG',
            onPressed: _busy ? null : _share,
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            children: <Widget>[
              RepaintBoundary(
                key: _boundaryKey,
                child: _NoteShareCard(note: widget.note),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(_busy ? 'Rendering…' : 'Share PNG'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Exports a 3× PNG in your app’s exports folder, then opens '
                'the share sheet.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteShareCard extends StatelessWidget {
  const _NoteShareCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final String body = note.plainText.trim();
    final String preview = body.length > 1400
        ? '${body.substring(0, 1400).trimRight()}…'
        : body;
    final String tags = note.tags.map((Tag tag) => '#${tag.name}').join('  ');
    return Container(
      width: 420,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEDEFEF)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF149EFE),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  size: 19,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 9),
              const Text(
                'MyNotes',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF001C30),
                ),
              ),
              const Spacer(),
              if (note.categoryName != null)
                Text(
                  note.categoryName!,
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 10,
                    color: Color(0xFF6B7280),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            note.displayTitle,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: Color(0xFF001C30),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            formatFullDate(note.updatedAt),
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 10,
              color: Color(0xB3001C30),
            ),
          ),
          const SizedBox(height: 16),
          Container(height: 2, color: const Color(0xFF149EFE)),
          const SizedBox(height: 16),
          if (preview.isNotEmpty)
            Text(
              preview,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 13,
                height: 1.65,
                color: Color(0xFF001C30),
              ),
            )
          else
            const Text(
              'An empty note',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: Color(0xB3001C30),
              ),
            ),
          const SizedBox(height: 22),
          if (tags.isNotEmpty)
            Text(
              tags,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 10,
                color: Color(0xFF149EFE),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                '${note.wordCount} words',
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10,
                  color: Color(0x66001C30),
                ),
              ),
              const Spacer(),
              const Text(
                'Exported from MyNotes',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 9,
                  color: Color(0x66001C30),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
