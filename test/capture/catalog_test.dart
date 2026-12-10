import 'package:easynotes_clone/features/capture/catalog/catalog_models.dart';
import 'package:easynotes_clone/features/capture/catalog/drawing_catalog.dart';
import 'package:easynotes_clone/features/capture/catalog/emoji_catalog.dart';
import 'package:easynotes_clone/features/capture/catalog/font_catalog.dart';
import 'package:easynotes_clone/features/capture/catalog/note_background_catalog.dart';
import 'package:easynotes_clone/features/capture/catalog/template_catalog.dart';
import 'package:easynotes_clone/core/database/note_document_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('note backgrounds', () {
    test('exposes 482 unique motifs across 12 packs and 582 slots', () {
      expect(NoteBackgroundCatalog.packs.length, 12);
      expect(NoteBackgroundCatalog.all.length, 482);
      expect(NoteBackgroundCatalog.slots.length, 582);
      expect(NoteBackgroundCatalog.uniqueMotifs, 482);
      expect(
        NoteBackgroundCatalog.all
            .map((NoteBackground item) => item.pack)
            .toSet()
            .length,
        12,
      );
      for (final MapEntry<String, int> pack
          in NoteBackgroundCatalog.packSizes.entries) {
        expect(NoteBackgroundCatalog.byPack(pack.key).length, pack.value);
      }
    });

    test('every background is free and has a visible gradient', () {
      for (final NoteBackground background in NoteBackgroundCatalog.all) {
        expect(background.isFree, isTrue);
        expect(background.startColor, isNot(background.endColor));
        expect(background.gradient.colors.length, 2);
      }
    });

    test('search is case-insensitive across names and packs', () {
      final List<NoteBackground> results = NoteBackgroundCatalog.search(
        'nature',
      );
      expect(results, isNotEmpty);
      expect(
        results.every((NoteBackground item) => item.pack == 'Nature'),
        isTrue,
      );
      expect(
        NoteBackgroundCatalog.byId(NoteBackgroundCatalog.all.first.id),
        isNotNull,
      );
      expect(NoteBackgroundCatalog.byId(null), isNull);
    });
  });

  group('drawing catalog', () {
    test('all packs have their planned free item counts', () {
      expect(DrawingCatalog.backgrounds.length, 184);
      expect(DrawingCatalog.backgroundSlots.length, 244);
      expect(DrawingCatalog.patterns.length, 288);
      expect(DrawingCatalog.stickers.length, 312);
      expect(DrawingCatalog.tapes.length, 271);
      expect(
        DrawingCatalog.backgrounds.every(
          (DrawingBackground item) => item.isFree,
        ),
        isTrue,
      );
      expect(
        DrawingCatalog.patterns.every((PatternStamp item) => item.isFree),
        isTrue,
      );
      expect(
        DrawingCatalog.stickers.every((StickerItem item) => item.isFree),
        isTrue,
      );
      expect(
        DrawingCatalog.tapes.every((WashiTape item) => item.isFree),
        isTrue,
      );
    });

    test('every sticker and tape has a renderable payload', () {
      for (final StickerItem sticker in DrawingCatalog.stickers) {
        expect(sticker.glyph, isNotEmpty);
      }
      for (final WashiTape tape in DrawingCatalog.tapes) {
        expect(tape.colors.length, greaterThanOrEqualTo(2));
        expect(tape.pattern, isA<WashiPattern>());
      }
    });
  });

  test('eighteen open font roles are available without gating', () {
    expect(NoteFontCatalog.all.length, 18);
    expect(NoteFontCatalog.all.every((NoteFont font) => font.isFree), isTrue);
    expect(NoteFontCatalog.byKey('missing').key, 'manrope');
    for (final NoteFont font in NoteFontCatalog.all) {
      expect(font.styleFor(16).fontSize, isNotNull);
    }
  });

  group('templates', () {
    test('contains the 33 planned templates with category counts', () {
      expect(TemplateCatalog.all.length, 33);
      expect(TemplateCatalog.byCategory('Lists').length, 10);
      expect(TemplateCatalog.byCategory('Plans').length, 10);
      expect(TemplateCatalog.byCategory('Journals').length, 7);
      expect(TemplateCatalog.byCategory('Ideas').length, 6);
      expect(TemplateCatalog.all.every((NoteTemplate t) => t.isFree), isTrue);
    });

    test('every template has decodable Delta and original copy', () {
      for (final NoteTemplate template in TemplateCatalog.all) {
        final String plain = NoteDocumentCodec.plainText(template.contentDelta);
        expect(plain, isNotEmpty);
        expect(template.noteTitle, isNotEmpty);
        expect(template.name, isNotEmpty);
      }
      expect(TemplateCatalog.search('grocery').single.key, 'grocery_list');
      expect(TemplateCatalog.byKey('missing'), isNull);
    });
  });

  test('emoji catalog has categories, search, and enough entries', () {
    expect(EmojiCatalog.all.length, greaterThan(240));
    expect(EmojiCatalog.categories.length, greaterThanOrEqualTo(8));
    expect(EmojiCatalog.byCategory('Food'), isNotEmpty);
    expect(
      EmojiCatalog.search('happy').every(
        (EmojiItem item) =>
            item.name.contains('happy') ||
            item.keywords.contains('happy') ||
            item.category.toLowerCase().contains('happy'),
      ),
      isTrue,
    );
    expect(EmojiCatalog.search('zz-no-emoji'), isEmpty);
    expect(EmojiCatalog.all.every((EmojiItem item) => item.isFree), isTrue);
  });
}
