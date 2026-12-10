import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/database/note_document_codec.dart';
import '../capture/data/attachment_repository.dart';

enum ImportFormat {
  docx('docx', 'Word document', 'Headings, lists, tables, and images'),
  markdown('md', 'Markdown', 'Headings, lists, tasks, quotes, code, links'),
  text('txt', 'Plain text', 'Paragraphs and [ ] / [x] checklists'),
  native('mynotes', 'MyNotes backup', 'Restore a complete library');

  const ImportFormat(this.extension, this.label, this.subtitle);

  final String extension;
  final String label;
  final String subtitle;

  static ImportFormat? fromPath(String path) {
    return switch (p.extension(path).toLowerCase()) {
      '.docx' => ImportFormat.docx,
      '.md' || '.markdown' => ImportFormat.markdown,
      '.txt' => ImportFormat.text,
      '.mynotes' => ImportFormat.native,
      _ => null,
    };
  }
}

class ImportedAttachment {
  const ImportedAttachment({
    required this.name,
    required this.bytes,
    required this.extension,
    required this.mimeType,
  });

  final String name;
  final Uint8List bytes;
  final String extension;
  final String mimeType;
}

class ImportedNote {
  const ImportedNote({
    required this.title,
    required this.delta,
    required this.plainText,
    required this.type,
    required this.sourceName,
    this.attachments = const <ImportedAttachment>[],
  });

  final String title;
  final String delta;
  final String plainText;
  final NoteType type;
  final String sourceName;
  final List<ImportedAttachment> attachments;

  String get preview {
    final String value = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (value.length <= 160) {
      return value;
    }
    return '${value.substring(0, 160).trimRight()}…';
  }
}

/// Parses DOCX, Markdown, and TXT files into canonical Quill Delta notes and
/// writes them through [NotesDao]. Images found in DOCX are copied into private
/// app storage as normal attachments.
class ImportService {
  ImportService([this._attachments]);

  final AttachmentRepository? _attachments;

  Future<List<ImportedNote>> parseFile(String path) async {
    final ImportFormat? format = ImportFormat.fromPath(path);
    if (format == null) {
      throw StateError('This file type is not supported.');
    }
    final Uint8List bytes = await File(path).readAsBytes();
    final String baseName = p.basenameWithoutExtension(path);
    return switch (format) {
      ImportFormat.markdown => await _parseMarkdown(
        _decodeText(bytes),
        baseName,
        p.dirname(path),
      ),
      ImportFormat.text => _parseText(_decodeText(bytes), baseName),
      ImportFormat.docx => _parseDocx(bytes, baseName),
      ImportFormat.native => throw StateError(
        'Restore .mynotes files from Backup & restore.',
      ),
    };
  }

  Future<List<int>> createNotes(
    List<ImportedNote> notes, {
    required NotesDao notesDao,
    int? categoryId,
    void Function(int done, int total)? onProgress,
  }) async {
    final List<int> created = <int>[];
    for (final (int index, ImportedNote note) in notes.indexed) {
      final int id = await notesDao.create(
        NewNote(
          title: note.title,
          contentDelta: note.delta,
          plainText: note.plainText,
          noteType: note.type,
          categoryId: categoryId,
          createdFrom: 'import',
          platformSource: 'import',
        ),
      );
      final AttachmentRepository? attachments = _attachments;
      if (attachments != null) {
        for (final ImportedAttachment attachment in note.attachments) {
          await attachments.importBytes(
            noteId: id,
            bytes: attachment.bytes,
            kind: 'image',
            name: attachment.name,
            extension: attachment.extension,
            mimeType: attachment.mimeType,
          );
        }
      }
      created.add(id);
      onProgress?.call(index + 1, notes.length);
    }
    return created;
  }

  Future<List<ImportedNote>> _parseMarkdown(
    String markdown,
    String baseName,
    String baseDirectory,
  ) async {
    final String normalised = markdown.replaceAll('\r\n', '\n');
    final List<_Block> blocks = <_Block>[];
    final List<ImportedAttachment> attachments = <ImportedAttachment>[];
    bool codeFence = false;
    String? title;
    for (final String raw in normalised.split('\n')) {
      final String line = raw.trimRight();
      final String trimmed = line.trimLeft();
      if (trimmed.startsWith('```')) {
        codeFence = !codeFence;
        continue;
      }
      if (codeFence) {
        blocks.add(_Block(text: line, code: true));
        continue;
      }
      if (trimmed.isEmpty) {
        blocks.add(const _Block(text: ''));
        continue;
      }
      if (RegExp(r'^([-*_])\1{2,}$').hasMatch(trimmed)) {
        continue;
      }
      final RegExpMatch? heading = RegExp(
        r'^(#{1,6})\s+(.*)$',
      ).firstMatch(trimmed);
      if (heading != null) {
        final int level = heading.group(1)!.length.clamp(1, 3);
        final String text = heading.group(2)!.trim();
        if (title == null && level == 1) {
          title = _cleanTitle(text);
          continue;
        }
        blocks.add(_Block(text: text, header: level));
        continue;
      }
      final RegExpMatch? task = RegExp(
        r'^[-*+]\s+\[([ xX])\]\s*(.*)$',
      ).firstMatch(trimmed);
      if (task != null) {
        blocks.add(
          _Block(
            text: task.group(2) ?? '',
            list: (task.group(1) ?? ' ').toLowerCase() == 'x'
                ? 'checked'
                : 'unchecked',
          ),
        );
        continue;
      }
      final RegExpMatch? bullet = RegExp(r'^[-*+]\s+(.*)$').firstMatch(trimmed);
      if (bullet != null) {
        blocks.add(_Block(text: bullet.group(1) ?? '', list: 'bullet'));
        continue;
      }
      final RegExpMatch? ordered = RegExp(
        r'^\d+[.)]\s+(.*)$',
      ).firstMatch(trimmed);
      if (ordered != null) {
        blocks.add(_Block(text: ordered.group(1) ?? '', list: 'ordered'));
        continue;
      }
      if (trimmed.startsWith('>')) {
        blocks.add(
          _Block(text: trimmed.replaceFirst(RegExp(r'^>\s?'), ''), quote: true),
        );
        continue;
      }
      final RegExpMatch? image = RegExp(
        r'^!\[([^\]]*)\]\(([^)]+)\)$',
      ).firstMatch(trimmed);
      if (image != null) {
        final String alt = image.group(1) ?? 'Image';
        final String location = image.group(2) ?? '';
        final ImportedAttachment? attachment = await _imageAttachment(
          location,
          baseDirectory,
        );
        if (attachment != null) {
          attachments.add(attachment);
        }
        blocks.add(
          _Block(
            text: attachment == null
                ? (location.isEmpty ? alt : '$alt ($location)')
                : '[Image: ${attachment.name}]',
          ),
        );
        continue;
      }
      blocks.add(_Block(text: trimmed));
    }

    title ??= _firstPlainTitle(blocks) ?? baseName;
    final List<_Block> body = blocks;
    while (body.isNotEmpty && body.first.text.trim().isEmpty) {
      body.removeAt(0);
    }
    final List<String> listKinds = body
        .where((_Block block) => block.list != null)
        .map((_Block block) => block.list!)
        .toList(growable: false);
    final bool checklist =
        listKinds.isNotEmpty &&
        listKinds.length ==
            body.where((_Block b) => b.text.trim().isNotEmpty).length &&
        listKinds.every(
          (String kind) => kind == 'checked' || kind == 'unchecked',
        );
    return <ImportedNote>[
      _buildNote(
        title: title,
        blocks: body,
        type: checklist ? NoteType.checklist : NoteType.rich,
        sourceName: baseName,
        attachments: attachments,
      ),
    ];
  }

  List<ImportedNote> _parseText(String text, String baseName) {
    final List<String> lines = text.replaceAll('\r\n', '\n').split('\n');
    final List<String> nonEmpty = lines
        .where((String line) => line.trim().isNotEmpty)
        .toList(growable: false);
    final RegExp taskPattern = RegExp(r'^\s*[-*]?\s*\[([ xX])\]\s*(.*)$');
    final int taskLines = nonEmpty.where(taskPattern.hasMatch).length;
    final bool checklist = taskLines > 0 && taskLines == nonEmpty.length;
    String? title;
    final List<String> contentLines = <String>[...lines];
    if (!checklist && nonEmpty.isNotEmpty) {
      final String first = nonEmpty.first.trim();
      if (first.length <= 120) {
        title = _cleanTitle(first);
        final int index = contentLines.indexWhere(
          (String line) => line.trim() == first,
        );
        if (index >= 0) {
          contentLines.removeAt(index);
        }
      }
    }
    final List<_Block> blocks = <_Block>[];
    for (final String line in contentLines) {
      final RegExpMatch? task = taskPattern.firstMatch(line);
      if (task != null) {
        blocks.add(
          _Block(
            text: task.group(2) ?? '',
            list: (task.group(1) ?? ' ').toLowerCase() == 'x'
                ? 'checked'
                : 'unchecked',
          ),
        );
      } else {
        blocks.add(_Block(text: line));
      }
    }
    return <ImportedNote>[
      _buildNote(
        title: title ?? baseName,
        blocks: blocks,
        type: checklist ? NoteType.checklist : NoteType.text,
        sourceName: baseName,
      ),
    ];
  }

  List<ImportedNote> _parseDocx(Uint8List bytes, String baseName) {
    final Archive archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final ArchiveFile? documentFile = _find(archive, 'word/document.xml');
    if (documentFile == null) {
      throw StateError('This Word file has no document.xml.');
    }
    final XmlDocument document = XmlDocument.parse(
      utf8.decode(documentFile.content, allowMalformed: true),
    );
    final XmlElement? body = _firstByLocal(document.rootElement, 'body');
    final List<_Block> blocks = <_Block>[];
    String? title;
    if (body != null) {
      for (final XmlElement element in body.children.whereType<XmlElement>()) {
        final String local = element.name.local;
        if (local == 'p') {
          final _Block? block = _docxParagraph(element);
          if (block == null) {
            continue;
          }
          if (title == null &&
              block.header == 1 &&
              block.text.trim().isNotEmpty) {
            title = _cleanTitle(block.text);
            continue;
          }
          blocks.add(block);
        } else if (local == 'tbl') {
          for (final XmlElement row in _byLocal(element, 'tr')) {
            final List<String> cells = <String>[];
            for (final XmlElement cell in _byLocal(row, 'tc')) {
              final String text = _byLocal(cell, 'p')
                  .map(_xmlText)
                  .where((String value) => value.isNotEmpty)
                  .join(' ');
              if (text.isNotEmpty) {
                cells.add(text);
              }
            }
            if (cells.isNotEmpty) {
              blocks.add(_Block(text: cells.join('  |  ')));
            }
          }
        }
      }
    }
    final List<ImportedAttachment> attachments = <ImportedAttachment>[];
    for (final ArchiveFile entry in archive) {
      if (!entry.name.startsWith('word/media/') || !entry.isFile) {
        continue;
      }
      final String ext = p
          .extension(entry.name)
          .replaceFirst('.', '')
          .toLowerCase();
      if (!<String>{'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'}.contains(ext)) {
        continue;
      }
      final Uint8List content = entry.content;
      attachments.add(
        ImportedAttachment(
          name: p.basename(entry.name),
          bytes: content,
          extension: ext.isEmpty ? 'bin' : ext,
          mimeType: _mimeFor(ext),
        ),
      );
    }
    title ??= _firstPlainTitle(blocks) ?? baseName;
    return <ImportedNote>[
      _buildNote(
        title: title,
        blocks: blocks,
        type: NoteType.rich,
        sourceName: baseName,
        attachments: attachments,
      ),
    ];
  }

  _Block? _docxParagraph(XmlElement paragraph) {
    final XmlElement? style = _firstByLocal(paragraph, 'pStyle');
    final String styleValue = style == null
        ? ''
        : (style.getAttribute('w:val') ?? style.getAttribute('val') ?? '')
              .toLowerCase();
    int? header;
    if (styleValue.contains('heading1') || styleValue == 'title') {
      header = 1;
    } else if (styleValue.contains('heading2')) {
      header = 2;
    } else if (styleValue.contains('heading3') ||
        styleValue.contains('heading4')) {
      header = 3;
    }
    final bool numbered = _firstByLocal(paragraph, 'numPr') != null;
    final bool quote = styleValue.contains('quote');
    String text = _xmlText(paragraph).replaceAll(RegExp(r'[ \t]+'), ' ').trim();
    if (text.isEmpty && header == null && !numbered && !quote) {
      return null;
    }
    String? list;
    if (text.startsWith('☒') ||
        text.startsWith('[x]') ||
        text.startsWith('[X]')) {
      list = 'checked';
      text = text.replaceFirst(RegExp(r'^(☒|\[[xX]\])\s*'), '');
    } else if (text.startsWith('☐') || text.startsWith('[ ]')) {
      list = 'unchecked';
      text = text.replaceFirst(RegExp(r'^(☐|\[ \])\s*'), '');
    } else if (numbered) {
      list = 'bullet';
    }
    return _Block(text: text, header: header, list: list, quote: quote);
  }

  Future<ImportedAttachment?> _imageAttachment(
    String location,
    String baseDirectory,
  ) async {
    if (location.isEmpty ||
        location.startsWith('http://') ||
        location.startsWith('https://') ||
        location.startsWith('data:')) {
      return null;
    }
    try {
      final File file = File(
        p.isAbsolute(location) ? location : p.join(baseDirectory, location),
      );
      if (!await file.exists()) {
        return null;
      }
      final String ext = p
          .extension(file.path)
          .replaceFirst('.', '')
          .toLowerCase();
      if (!<String>{'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'}.contains(ext)) {
        return null;
      }
      return ImportedAttachment(
        name: p.basename(file.path),
        bytes: await file.readAsBytes(),
        extension: ext.isEmpty ? 'bin' : ext,
        mimeType: _mimeFor(ext),
      );
    } on Object {
      return null;
    }
  }

  ImportedNote _buildNote({
    required String title,
    required List<_Block> blocks,
    required NoteType type,
    required String sourceName,
    List<ImportedAttachment> attachments = const <ImportedAttachment>[],
  }) {
    final List<Map<String, Object?>> ops = <Map<String, Object?>>[];
    for (final _Block block in blocks) {
      final Map<String, Object?> attributes = <String, Object?>{};
      if (block.header != null) {
        attributes['header'] = block.header;
      }
      if (block.list != null) {
        attributes['list'] = block.list;
      }
      if (block.quote) {
        attributes['blockquote'] = true;
      }
      if (block.code) {
        attributes['code-block'] = true;
      }
      if (block.text.isNotEmpty) {
        ops.addAll(_inlineOps(block.text));
      }
      ops.add(<String, Object?>{
        'insert': '\n',
        if (attributes.isNotEmpty) 'attributes': attributes,
      });
    }
    if (ops.isEmpty) {
      ops.add(<String, Object?>{'insert': '\n'});
    }
    final String delta = NoteDocumentCodec.encodeOps(ops);
    return ImportedNote(
      title: title,
      delta: delta,
      plainText: NoteDocumentCodec.plainText(delta),
      type: type,
      sourceName: sourceName,
      attachments: attachments,
    );
  }

  static List<Map<String, Object?>> _inlineOps(String text) {
    final List<Map<String, Object?>> ops = <Map<String, Object?>>[];
    final RegExp pattern = RegExp(
      r'(\*\*[^*]+\*\*|__[^_]+__|\*[^*]+\*|_[^_]+_|~~[^~]+~~|`[^`]+`|\[[^\]]+\]\([^)]+\))',
    );
    int index = 0;
    for (final RegExpMatch match in pattern.allMatches(text)) {
      if (match.start > index) {
        ops.add(<String, Object?>{
          'insert': text.substring(index, match.start),
        });
      }
      final String token = match.group(0)!;
      if (token.startsWith('**') || token.startsWith('__')) {
        ops.add(<String, Object?>{
          'insert': token.substring(2, token.length - 2),
          'attributes': <String, Object?>{'bold': true},
        });
      } else if (token.startsWith('~~')) {
        ops.add(<String, Object?>{
          'insert': token.substring(2, token.length - 2),
          'attributes': <String, Object?>{'strike': true},
        });
      } else if (token.startsWith('`')) {
        ops.add(<String, Object?>{
          'insert': token.substring(1, token.length - 1),
          'attributes': <String, Object?>{'code': true},
        });
      } else if (token.startsWith('[')) {
        final RegExpMatch? link = RegExp(
          r'^\[([^\]]+)\]\(([^)]+)\)$',
        ).firstMatch(token);
        ops.add(<String, Object?>{
          'insert': link?.group(1) ?? token,
          if (link != null)
            'attributes': <String, Object?>{'link': link.group(2)},
        });
      } else {
        ops.add(<String, Object?>{
          'insert': token.substring(1, token.length - 1),
          'attributes': <String, Object?>{'italic': true},
        });
      }
      index = match.end;
    }
    if (index < text.length) {
      ops.add(<String, Object?>{'insert': text.substring(index)});
    }
    return ops;
  }

  static String _decodeText(Uint8List bytes) {
    if (bytes.length >= 2) {
      if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
        return _decodeUtf16(bytes.sublist(2), littleEndian: true);
      }
      if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
        return _decodeUtf16(bytes.sublist(2), littleEndian: false);
      }
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return utf8.decode(bytes, allowMalformed: true);
    }
  }

  static String _decodeUtf16(Uint8List bytes, {required bool littleEndian}) {
    final List<int> units = <int>[];
    for (int i = 0; i + 1 < bytes.length; i += 2) {
      final int unit = littleEndian
          ? bytes[i] | (bytes[i + 1] << 8)
          : (bytes[i] << 8) | bytes[i + 1];
      units.add(unit);
    }
    return String.fromCharCodes(units);
  }

  static String? _firstPlainTitle(List<_Block> blocks) {
    for (final _Block block in blocks) {
      if (block.text.trim().isEmpty) {
        continue;
      }
      if (block.list != null || block.code) {
        return null;
      }
      if (block.text.trim().length <= 120) {
        return _cleanTitle(block.text);
      }
      return null;
    }
    return null;
  }

  static String _cleanTitle(String value) {
    return value.replaceAll(RegExp(r'[*_`~]+'), '').trim();
  }

  static String _xmlText(XmlElement element) {
    final StringBuffer buffer = StringBuffer();
    for (final XmlNode node in element.descendants) {
      if (node is! XmlElement) {
        continue;
      }
      final String local = node.name.local;
      if (local == 't' && node.innerText.isNotEmpty) {
        buffer.write(node.innerText);
      } else if (local == 'tab') {
        buffer.write(' ');
      } else if (local == 'br' || local == 'cr') {
        buffer.write('\n');
      }
    }
    return buffer.toString();
  }

  static XmlElement? _firstByLocal(XmlElement root, String local) {
    for (final XmlElement element in root.descendants.whereType<XmlElement>()) {
      if (element.name.local == local) {
        return element;
      }
    }
    return null;
  }

  static Iterable<XmlElement> _byLocal(XmlElement root, String local) {
    return root.descendants.whereType<XmlElement>().where(
      (XmlElement element) => element.name.local == local,
    );
  }

  static ArchiveFile? _find(Archive archive, String name) {
    for (final ArchiveFile file in archive) {
      if (file.name == name) {
        return file;
      }
    }
    return null;
  }

  static String _mimeFor(String extension) {
    return switch (extension.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'bmp' => 'image/bmp',
      'tif' || 'tiff' => 'image/tiff',
      _ => 'application/octet-stream',
    };
  }
}

class _Block {
  const _Block({
    required this.text,
    this.header,
    this.list,
    this.quote = false,
    this.code = false,
  });

  final String text;
  final int? header;
  final String? list;
  final bool quote;
  final bool code;
}
