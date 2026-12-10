import 'dart:convert';

import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/core/database/note_document_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NoteDocumentCodec', () {
    test('reads legacy {"ops": [...]} rows and new arrays', () {
      const String legacy =
          '{"ops":[{"insert":"A quiet place\\n"},{"insert":"for notes\\n"}]}';
      const String array =
          '[{"insert":"A quiet place\\n"},{"insert":"for notes\\n"}]';
      expect(NoteDocumentCodec.plainText(legacy), 'A quiet place\nfor notes');
      expect(NoteDocumentCodec.plainText(array), 'A quiet place\nfor notes');
      expect(NoteDocumentCodec.decodeOps('not json'), hasLength(1));
    });

    test('converts plain text to paragraphs and back', () {
      final String delta = NoteDocumentCodec.textDelta('First line\n\nThird');
      expect(NoteDocumentCodec.plainText(delta), 'First line\n\nThird');
      expect(NoteDocumentCodec.wordCount(delta), 3);
      expect(NoteDocumentCodec.characterCount(delta), 15);
    });

    test('checklist Delta round-trips checked and indented rows', () {
      const List<ChecklistItem> items = <ChecklistItem>[
        ChecklistItem(index: 0, text: 'Water plants', checked: true),
        ChecklistItem(index: 1, text: 'Plan meals', checked: false, indent: 1),
        ChecklistItem(index: 2, text: 'Call family', checked: false),
      ];
      final String delta = NoteDocumentCodec.checklistDelta(items);
      final List<ChecklistItem> decoded = NoteDocumentCodec.checklistItems(
        delta,
      );
      expect(decoded, hasLength(3));
      expect(decoded[0].text, 'Water plants');
      expect(decoded[0].checked, isTrue);
      expect(decoded[1].indent, 1);
      expect(decoded[2].checked, isFalse);
      expect(
        NoteDocumentCodec.plainText(delta),
        'Water plants\nPlan meals\nCall family',
      );
    });

    test('plain-text fallback becomes unchecked checklist rows', () {
      final String delta = NoteDocumentCodec.textToChecklistDelta(
        'Milk\nEggs\n\nBread',
      );
      final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(delta);
      expect(items.map((ChecklistItem item) => item.text), <String>[
        'Milk',
        'Eggs',
        'Bread',
      ]);
      expect(items.every((ChecklistItem item) => !item.checked), isTrue);
    });

    test('renders HTML with headings, inline formatting, and escapes', () {
      final String delta = jsonEncode(<Map<String, Object?>>[
        <String, Object?>{'insert': 'Heading'},
        <String, Object?>{
          'insert': '\n',
          'attributes': <String, Object?>{'header': 1},
        },
        <String, Object?>{'insert': 'bold & '},
        <String, Object?>{
          'insert': 'safe',
          'attributes': <String, Object?>{'bold': true},
        },
        <String, Object?>{'insert': '\n'},
      ]);
      final String html = NoteDocumentCodec.html(delta);
      expect(html, contains('<h1>Heading</h1>'));
      expect(html, contains('<strong>safe</strong>'));
      expect(html, contains('bold &amp;'));
    });

    test('preview flattens whitespace and truncates', () {
      final String delta = NoteDocumentCodec.textDelta('a\n\nb   c');
      expect(NoteDocumentCodec.preview(delta), 'a b c');
      expect(NoteDocumentCodec.preview(delta, maxLength: 2), endsWith('…'));
    });
  });
}
