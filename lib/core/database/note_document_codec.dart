import 'dart:convert';

import 'models.dart';

/// Converts the canonical Quill Delta JSON into every representation the app
/// needs: plain text previews, search text, HTML export, and checklist rows.
///
/// The stored format is a JSON array of Delta operations. Older seed rows use
/// `{"ops": [...]}`; both are accepted so existing databases keep working.
abstract final class NoteDocumentCodec {
  static const String _emptyDelta = '[{"insert":"\\n"}]';

  static String get empty => _emptyDelta;

  /// Decodes the stored JSON into a plain list of Delta operations.
  static List<Map<String, Object?>> decodeOps(String? deltaJson) {
    if (deltaJson == null || deltaJson.trim().isEmpty) {
      return _defaultOps();
    }
    try {
      final Object? decoded = jsonDecode(deltaJson);
      final Object? ops = decoded is Map<String, Object?>
          ? decoded['ops']
          : decoded;
      if (ops is! List) {
        return _defaultOps();
      }
      return ops
          .whereType<Map<Object?, Object?>>()
          .map(
            (Map<Object?, Object?> op) =>
                op.map<String, Object?>((Object? key, Object? value) {
                  return MapEntry<String, Object?>(key.toString(), value);
                }),
          )
          .toList(growable: false);
    } on FormatException {
      return _defaultOps();
    }
  }

  /// Encodes Delta operations as the canonical stored string.
  static String encodeOps(List<Map<String, Object?>> ops) {
    return jsonEncode(ops);
  }

  /// Plain text used for previews, search, and word counts.
  static String plainText(String? deltaJson) {
    final StringBuffer buffer = StringBuffer();
    for (final Map<String, Object?> op in decodeOps(deltaJson)) {
      final Object? insert = op['insert'];
      if (insert is String) {
        buffer.write(insert);
      } else if (insert is Map) {
        buffer.write(' ');
      }
    }
    return buffer.toString().replaceFirst(RegExp(r'\n$'), '');
  }

  static String preview(String? deltaJson, {int maxLength = 220}) {
    final String text = plainText(
      deltaJson,
    ).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= maxLength) {
      return text;
    }
    return '${text.substring(0, maxLength).trimRight()}…';
  }

  static int wordCount(String? deltaJson) {
    final Iterable<String> words = plainText(
      deltaJson,
    ).split(RegExp(r'\s+')).where((String word) => word.trim().isNotEmpty);
    return words.length;
  }

  static int characterCount(String? deltaJson) {
    return plainText(deltaJson).replaceAll('\n', '').length;
  }

  /// Extracts checklist lines from Delta. Lines tagged with `list:
  /// checked|unchecked` become items. If [fallbackToLines] is true and the
  /// document has no tagged checklist lines, every non-empty line is used.
  static List<ChecklistItem> checklistItems(
    String? deltaJson, {
    bool fallbackToLines = false,
  }) {
    final List<_ParsedLine> lines = _parseLines(deltaJson);
    final List<ChecklistItem> tagged = <ChecklistItem>[];
    int index = 0;
    for (final _ParsedLine line in lines) {
      final String? list = line.attributes['list'] as String?;
      if (list == 'checked' || list == 'unchecked') {
        tagged.add(
          ChecklistItem(
            index: index++,
            text: line.text,
            checked: list == 'checked',
            indent: (line.attributes['indent'] as num?)?.toInt() ?? 0,
          ),
        );
      }
    }
    if (tagged.isNotEmpty || !fallbackToLines) {
      return tagged;
    }
    final List<ChecklistItem> plain = <ChecklistItem>[];
    for (final _ParsedLine line in lines) {
      if (line.text.trim().isEmpty) {
        continue;
      }
      plain.add(
        ChecklistItem(
          index: plain.length,
          text: line.text,
          checked: false,
          indent: (line.attributes['indent'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return plain;
  }

  /// Serializes checklist rows back to canonical Delta with Quill's
  /// `checked`/`unchecked` list attributes.
  static String checklistDelta(List<ChecklistItem> items) {
    if (items.isEmpty) {
      return _emptyDelta;
    }
    final List<Map<String, Object?>> ops = <Map<String, Object?>>[];
    for (final ChecklistItem item in items) {
      final Map<String, Object?> attributes = <String, Object?>{
        'list': item.checked ? 'checked' : 'unchecked',
      };
      if (item.indent > 0) {
        attributes['indent'] = item.indent;
      }
      ops.add(<String, Object?>{
        'insert': '${item.text}\n',
        'attributes': attributes,
      });
    }
    return encodeOps(ops);
  }

  /// Converts plain text into rich-text Delta, one paragraph per line.
  static String textDelta(String text) {
    if (text.isEmpty) {
      return _emptyDelta;
    }
    final List<Map<String, Object?>> ops = <Map<String, Object?>>[];
    final List<String> lines = text.replaceAll('\r\n', '\n').split('\n');
    for (final String line in lines) {
      ops.add(<String, Object?>{'insert': '$line\n'});
    }
    return encodeOps(ops);
  }

  /// Converts plain text into checklist Delta with unchecked rows.
  static String textToChecklistDelta(String text) {
    final Iterable<String> lines = text
        .replaceAll('\r\n', '\n')
        .split('\n')
        .where((String line) => line.trim().isNotEmpty);
    return checklistDelta(<ChecklistItem>[
      for (final (int index, String line) in lines.indexed)
        ChecklistItem(index: index, text: line.trim(), checked: false),
    ]);
  }

  /// Minimal, dependency-free HTML rendering for the `content_html` cache.
  static String html(String? deltaJson) {
    final List<_ParsedLine> lines = _parseLines(deltaJson);
    final StringBuffer output = StringBuffer();
    String openList = '';

    void closeList() {
      if (openList.isEmpty) {
        return;
      }
      output.writeln('</$openList>');
      openList = '';
    }

    for (final _ParsedLine line in lines) {
      final String? list = line.attributes['list'] as String?;
      final bool listLine = list != null;
      final String tag = switch (list) {
        'ordered' => 'ol',
        'bullet' || 'checked' || 'unchecked' => 'ul',
        _ => '',
      };

      if (!listLine) {
        closeList();
      } else if (tag.isNotEmpty && tag != openList) {
        closeList();
        output.writeln('<$tag>');
        openList = tag;
      }

      final String inline = _inlineHtml(line.ops);
      if (listLine) {
        final String marker = list == 'checked'
            ? '<span class="checkbox checked">✓</span> '
            : list == 'unchecked'
            ? '<span class="checkbox">☐</span> '
            : '';
        output.writeln('<li class="list-$list">$marker$inline</li>');
        continue;
      }

      final Object? header = line.attributes['header'];
      if (header is num) {
        final int level = header.toInt().clamp(1, 3);
        output.writeln('<h$level>$inline</h$level>');
      } else if (line.attributes['blockquote'] == true) {
        output.writeln('<blockquote>$inline</blockquote>');
      } else if (line.attributes['code-block'] == true) {
        output.writeln('<pre><code>$inline</code></pre>');
      } else if (line.text.isEmpty) {
        output.writeln('<p><br></p>');
      } else {
        output.writeln('<p>$inline</p>');
      }
    }
    closeList();
    return output.toString().trim();
  }

  static List<_ParsedLine> _parseLines(String? deltaJson) {
    final List<_ParsedLine> lines = <_ParsedLine>[];
    final List<_InlineOp> currentOps = <_InlineOp>[];
    final StringBuffer currentText = StringBuffer();
    Map<String, Object?> currentAttributes = const <String, Object?>{};

    void finishLine() {
      lines.add(
        _ParsedLine(
          text: currentText.toString(),
          ops: List<_InlineOp>.unmodifiable(currentOps),
          attributes: Map<String, Object?>.unmodifiable(currentAttributes),
        ),
      );
      currentText.clear();
      currentOps.clear();
      currentAttributes = const <String, Object?>{};
    }

    for (final Map<String, Object?> op in decodeOps(deltaJson)) {
      final Object? insert = op['insert'];
      final Map<String, Object?> attributes =
          (op['attributes'] as Map<Object?, Object?>? ??
                  const <Object?, Object?>{})
              .map<String, Object?>((Object? key, Object? value) {
                return MapEntry<String, Object?>(key.toString(), value);
              });
      if (insert is! String) {
        currentOps.add(_InlineOp(text: ' ', attributes: attributes));
        currentText.write(' ');
        continue;
      }

      final List<String> chunks = insert.split('\n');
      for (int i = 0; i < chunks.length; i++) {
        final String chunk = chunks[i];
        if (chunk.isNotEmpty) {
          currentOps.add(_InlineOp(text: chunk, attributes: attributes));
          currentText.write(chunk);
        }
        if (i < chunks.length - 1) {
          currentAttributes = attributes;
          finishLine();
        }
      }
    }
    if (currentText.isNotEmpty || currentOps.isNotEmpty) {
      finishLine();
    }
    if (lines.isNotEmpty && lines.last.text.isEmpty && lines.last.ops.isEmpty) {
      lines.removeLast();
    }
    return lines;
  }

  static String _inlineHtml(List<_InlineOp> ops) {
    final StringBuffer buffer = StringBuffer();
    for (final _InlineOp op in ops) {
      String text = _escape(op.text);
      final Map<String, Object?> attributes = op.attributes;
      final Object? link = attributes['link'];
      if (link is String && link.isNotEmpty) {
        text = '<a href="${_escape(link)}">$text</a>';
      }
      if (attributes['bold'] == true) {
        text = '<strong>$text</strong>';
      }
      if (attributes['italic'] == true) {
        text = '<em>$text</em>';
      }
      if (attributes['underline'] == true) {
        text = '<u>$text</u>';
      }
      if (attributes['strike'] == true) {
        text = '<s>$text</s>';
      }
      final Object? color = attributes['color'];
      if (color is String && color.isNotEmpty) {
        text = '<span style="color:$color">$text</span>';
      }
      final Object? background = attributes['background'];
      if (background is String && background.isNotEmpty) {
        text = '<span style="background-color:$background">$text</span>';
      }
      buffer.write(text);
    }
    return buffer.toString();
  }

  static String _escape(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  static List<Map<String, Object?>> _defaultOps() {
    return <Map<String, Object?>>[
      <String, Object?>{'insert': '\n'},
    ];
  }
}

class _ParsedLine {
  const _ParsedLine({
    required this.text,
    required this.ops,
    required this.attributes,
  });

  final String text;
  final List<_InlineOp> ops;
  final Map<String, Object?> attributes;
}

class _InlineOp {
  const _InlineOp({required this.text, required this.attributes});

  final String text;
  final Map<String, Object?> attributes;
}
