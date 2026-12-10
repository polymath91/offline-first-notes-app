import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/database/note_document_codec.dart';
import '../../core/storage/app_paths.dart';
import '../../core/utils/dates.dart';

/// PDF, text, checklist, and print output for a single note (§5.5).
class NoteExportService {
  NoteExportService(this._notes, this._paths);

  final NotesDao _notes;
  final AppPaths _paths;

  static final PdfColor _ink = PdfColor.fromHex('#001C30');
  static final PdfColor _muted = PdfColor.fromHex('#6B7280');
  static final PdfColor _primary = PdfColor.fromHex('#149EFE');
  static final PdfColor _line = PdfColor.fromHex('#E5E7EB');

  Future<Uint8List> buildPdf(
    Note note, {
    PdfPageFormat format = PdfPageFormat.a4,
  }) async {
    pw.Font? font;
    try {
      font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/Manrope-Variable.ttf'),
      );
    } on Object {
      font = null;
    }
    final pw.Document document = pw.Document(
      theme: font == null ? null : pw.ThemeData.withFont(base: font),
      title: note.displayTitle,
      author: 'MyNotes',
    );
    final List<Uint8List> images = await _imageBytes(note);
    final List<_PdfLine> lines = _lines(note);
    final bool checklist = note.type == NoteType.checklist;
    final String bodyFont = note.fontKey ?? 'Manrope';

    document.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 42),
        header: (pw.Context context) {
          if (context.pageNumber == 1) {
            return pw.SizedBox.shrink();
          }
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(bottom: 14),
            child: pw.Text(
              note.displayTitle,
              style: pw.TextStyle(fontSize: 8, color: _muted),
            ),
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 14),
            child: pw.Text(
              '${context.pageNumber} / ${context.pagesCount}',
              style: pw.TextStyle(fontSize: 9, color: _muted),
            ),
          );
        },
        build: (pw.Context context) {
          return <pw.Widget>[
            pw.Text(
              note.displayTitle,
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
                lineSpacing: 2,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Wrap(
              spacing: 10,
              runSpacing: 4,
              children: <pw.Widget>[
                if (note.categoryName != null)
                  pw.Text(
                    note.categoryName!,
                    style: pw.TextStyle(fontSize: 9, color: _muted),
                  ),
                pw.Text(
                  formatFullDate(note.updatedAt),
                  style: pw.TextStyle(fontSize: 9, color: _muted),
                ),
                pw.Text(
                  '${note.wordCount} words',
                  style: pw.TextStyle(fontSize: 9, color: _muted),
                ),
                pw.Text(
                  'Font: $bodyFont',
                  style: pw.TextStyle(fontSize: 9, color: _muted),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Container(height: 1.2, color: _primary),
            pw.SizedBox(height: 16),
            if (note.tags.isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text(
                  note.tags.map((Tag tag) => '#${tag.name}').join('  '),
                  style: pw.TextStyle(fontSize: 9, color: _primary),
                ),
              ),
            if (checklist)
              ...lines.map((_PdfLine line) => _checklistRow(line))
            else
              ...lines.map((_PdfLine line) => _bodyLine(line)),
            if (images.isNotEmpty) ...<pw.Widget>[
              pw.SizedBox(height: 18),
              pw.Text(
                'Attachments',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: _ink,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <pw.Widget>[
                  for (final Uint8List bytes in images)
                    pw.ClipRRect(
                      horizontalRadius: 6,
                      verticalRadius: 6,
                      child: pw.Image(
                        pw.MemoryImage(bytes),
                        width: 220,
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ],
            pw.SizedBox(height: 24),
            pw.Container(
              alignment: pw.Alignment.center,
              child: pw.Text(
                'Exported from MyNotes',
                style: pw.TextStyle(fontSize: 8, color: _muted),
              ),
            ),
          ];
        },
      ),
    );
    return document.save();
  }

  pw.Widget _bodyLine(_PdfLine line) {
    if (line.text.trim().isEmpty) {
      return pw.SizedBox(height: 8);
    }
    if (line.code) {
      return pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 6),
        padding: const pw.EdgeInsets.all(6),
        color: PdfColor.fromHex('#F3F4F6'),
        child: pw.Text(
          line.text,
          style: pw.TextStyle(
            font: pw.Font.courier(),
            fontSize: 9,
            color: _ink,
          ),
        ),
      );
    }
    if (line.header != null) {
      final double size = switch (line.header) {
        1 => 18,
        2 => 15,
        _ => 12.5,
      };
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
        child: pw.Text(
          line.text,
          style: pw.TextStyle(
            fontSize: size,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
        ),
      );
    }
    if (line.quote) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 6),
        padding: const pw.EdgeInsets.only(left: 10, top: 2, bottom: 2),
        decoration: pw.BoxDecoration(
          border: pw.Border(left: pw.BorderSide(color: _line, width: 2.5)),
        ),
        child: pw.Text(
          line.text,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontStyle: pw.FontStyle.italic,
            color: _muted,
          ),
        ),
      );
    }
    if (line.list != null) {
      final String marker = switch (line.list) {
        'ordered' => '1.',
        _ => '•',
      };
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3, left: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.SizedBox(
              width: 18,
              child: pw.Text(
                marker,
                style: pw.TextStyle(fontSize: 11, color: _primary),
              ),
            ),
            pw.Expanded(
              child: pw.Text(
                line.text,
                style: pw.TextStyle(fontSize: 11, color: _ink, lineSpacing: 2),
              ),
            ),
          ],
        ),
      );
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Text(
        line.text,
        style: pw.TextStyle(fontSize: 11, color: _ink, lineSpacing: 2.4),
      ),
    );
  }

  pw.Widget _checklistRow(_PdfLine line) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Container(
            width: 10,
            height: 10,
            margin: const pw.EdgeInsets.only(top: 2, right: 7),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: line.checked ? _primary : _muted),
              color: line.checked ? _primary : null,
            ),
            alignment: pw.Alignment.center,
            child: line.checked
                ? pw.Text(
                    '✓',
                    style: pw.TextStyle(fontSize: 7, color: PdfColors.white),
                  )
                : null,
          ),
          pw.Expanded(
            child: pw.Text(
              line.text,
              style: pw.TextStyle(
                fontSize: 11,
                color: line.checked ? _muted : _ink,
                decoration: line.checked ? pw.TextDecoration.lineThrough : null,
                lineSpacing: 2.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_PdfLine> _lines(Note note) {
    if (note.type == NoteType.checklist) {
      final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(
        note.contentDelta,
        fallbackToLines: true,
      );
      return items
          .map(
            (ChecklistItem item) => _PdfLine(
              text: item.text,
              checked: item.checked,
              list: item.checked ? 'checked' : 'unchecked',
            ),
          )
          .toList(growable: false);
    }
    final List<_PdfLine> lines = <_PdfLine>[];
    final StringBuffer buffer = StringBuffer();
    Map<String, Object?> attributes = const <String, Object?>{};
    void finish() {
      lines.add(
        _PdfLine(
          text: buffer.toString(),
          header: (attributes['header'] as num?)?.toInt(),
          list: attributes['list'] as String?,
          quote: attributes['blockquote'] == true,
          code: attributes['code-block'] == true,
          checked: attributes['list'] == 'checked',
        ),
      );
      buffer.clear();
      attributes = const <String, Object?>{};
    }

    for (final Map<String, Object?> op in NoteDocumentCodec.decodeOps(
      note.contentDelta,
    )) {
      final Object? insert = op['insert'];
      final Map<String, Object?> opAttributes =
          (op['attributes'] as Map<Object?, Object?>? ??
                  const <Object?, Object?>{})
              .map<String, Object?>(
                (Object? key, Object? value) =>
                    MapEntry<String, Object?>(key.toString(), value),
              );
      if (insert is! String) {
        buffer.write(' ');
        continue;
      }
      final List<String> chunks = insert.split('\n');
      for (int i = 0; i < chunks.length; i++) {
        buffer.write(chunks[i]);
        if (i < chunks.length - 1) {
          attributes = opAttributes;
          finish();
        }
      }
    }
    if (buffer.isNotEmpty) {
      finish();
    }
    return lines;
  }

  Future<List<Uint8List>> _imageBytes(Note note) async {
    final List<Attachment> attachments = await _notes.attachmentsForNote(
      note.id,
    );
    final List<Uint8List> result = <Uint8List>[];
    for (final Attachment attachment in attachments) {
      if (attachment.kind != 'image' && attachment.kind != 'drawing') {
        continue;
      }
      final String? relative = attachment.localPath;
      if (relative == null || relative.isEmpty) {
        continue;
      }
      final File file = File(_paths.resolve(relative));
      if (!await file.exists()) {
        continue;
      }
      try {
        final Uint8List bytes = await file.readAsBytes();
        final img.Image? decoded = img.decodeImage(bytes);
        if (decoded == null) {
          continue;
        }
        result.add(Uint8List.fromList(img.encodePng(decoded, level: 6)));
      } on Object {
        // A malformed attachment should not abort the whole export.
      }
    }
    return result;
  }

  String noteText(Note note, {bool markdown = false}) {
    if (note.type == NoteType.checklist) {
      final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(
        note.contentDelta,
        fallbackToLines: true,
      );
      return items
          .map(
            (ChecklistItem item) =>
                '${markdown ? '- ' : ''}[${item.checked ? 'x' : ' '}] ${item.text}',
          )
          .join('\n');
    }
    return note.plainText;
  }

  Future<void> shareText(
    Note note, {
    bool markdown = false,
    bool checklistOnly = false,
  }) async {
    final String body = checklistOnly
        ? noteText(note, markdown: markdown)
        : '${note.displayTitle}\n\n${note.plainText}';
    await SharePlus.instance.share(
      ShareParams(text: body, subject: note.displayTitle),
    );
  }

  Future<void> copyText(Note note, {bool markdown = false}) async {
    await Clipboard.setData(
      ClipboardData(
        text: '${note.displayTitle}\n\n${noteText(note, markdown: markdown)}',
      ),
    );
  }

  Future<void> sharePdf(Note note) async {
    final Uint8List bytes = await buildPdf(note);
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${_safeName(note.displayTitle)}.pdf',
    );
  }

  Future<bool> print(Note note) {
    return Printing.layoutPdf(
      name: note.displayTitle,
      onLayout: (PdfPageFormat format) => buildPdf(note, format: format),
    );
  }

  static String _safeName(String value) {
    final String cleaned = value
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty
        ? 'MyNotes note'
        : cleaned.substring(0, cleaned.length.clamp(0, 70));
  }
}

class _PdfLine {
  const _PdfLine({
    required this.text,
    this.header,
    this.list,
    this.quote = false,
    this.code = false,
    this.checked = false,
  });

  final String text;
  final int? header;
  final String? list;
  final bool quote;
  final bool code;
  final bool checked;
}
