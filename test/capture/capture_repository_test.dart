import 'dart:io';
import 'dart:typed_data';

import 'package:easynotes_clone/core/database/app_database.dart';
import 'package:easynotes_clone/core/database/daos/notes_dao.dart';
import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/core/database/note_document_codec.dart';
import 'package:easynotes_clone/core/storage/app_paths.dart';
import 'package:easynotes_clone/features/capture/catalog/catalog_models.dart';
import 'package:easynotes_clone/features/capture/data/attachment_repository.dart';
import 'package:easynotes_clone/features/capture/data/background_repository.dart';
import 'package:easynotes_clone/features/capture/data/drawing_models.dart';
import 'package:easynotes_clone/features/capture/data/drawing_repository.dart';
import 'package:easynotes_clone/features/capture/data/template_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory root;
  late AppDatabase database;
  late AppPaths paths;
  late NotesDao notes;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('mynotes_phase3');
    paths = AppPaths(root);
    await paths.ensureLayout();
    database = await AppDatabase.open(
      path: p.join(root.path, 'test.db'),
      singleInstance: false,
    );
    notes = NotesDao(database.db, fts5Enabled: database.fts5Enabled);
    await database.db.delete('notes');
  });

  tearDown(() async {
    await database.close();
    await root.delete(recursive: true);
  });

  Future<int> createNote() {
    return notes.create(
      NewNote(
        title: 'Capture note',
        contentDelta: NoteDocumentCodec.textDelta('Some text'),
        plainText: 'Some text',
        noteType: NoteType.rich,
      ),
    );
  }

  test(
    'attachments copy into app storage, update flags, and clean up',
    () async {
      final AttachmentRepository repository = AttachmentRepository(
        database.db,
        paths,
      );
      final int noteId = await createNote();
      final File source = File(p.join(root.path, 'source.txt'));
      await source.writeAsString('hello attachment');

      final Attachment file = await repository.importFile(
        noteId: noteId,
        sourcePath: source.path,
        kind: 'file',
        processImage: false,
      );
      expect(file.kind, 'file');
      expect(file.localPath, isNotNull);
      expect(await File(paths.resolve(file.localPath!)).exists(), isTrue);
      expect((await notes.byId(noteId))!.hasAttachments, isTrue);
      expect((await repository.listForNote(noteId)).length, 1);
      expect((await repository.summary()).count, 1);

      await repository.remove(file.id);
      expect(await File(paths.resolve(file.localPath!)).exists(), isFalse);
      expect((await notes.byId(noteId))!.hasAttachments, isFalse);
    },
  );

  test('image attachments are normalized to WebP with dimensions', () async {
    final AttachmentRepository repository = AttachmentRepository(
      database.db,
      paths,
    );
    final int noteId = await createNote();
    final img.Image image = img.Image(width: 1800, height: 900);
    img.fill(image, color: img.ColorRgb8(20, 100, 180));
    final File source = File(p.join(root.path, 'photo.png'));
    await source.writeAsBytes(img.encodePng(image));

    final Attachment attachment = await repository.importFile(
      noteId: noteId,
      sourcePath: source.path,
      kind: 'image',
    );
    expect(attachment.localPath, endsWith('.webp'));
    expect(attachment.width, 1800);
    expect(attachment.height, 900);
    expect(attachment.width, isNotNull);
    expect(attachment.byteSize, greaterThan(0));
  });

  test(
    'presentation updates persist font, spacing, alignment, and paper',
    () async {
      final int noteId = await createNote();
      await notes.updatePresentation(
        noteId,
        fontKey: 'caveat',
        fontSize: 22,
        lineHeight: 1.8,
        textAlign: 2,
        backgroundId: 10001,
        stickyColor: '#EBF19B',
      );
      final Note note = (await notes.byId(noteId))!;
      expect(note.fontKey, 'caveat');
      expect(note.fontSize, 22);
      expect(note.lineHeight, 1.8);
      expect(note.textAlign, 2);
      expect(note.backgroundId, 10001);
      expect(note.stickyColor, '#EBF19B');

      await notes.updatePresentation(
        noteId,
        clearBackground: true,
        clearStickyColor: true,
      );
      final Note cleared = (await notes.byId(noteId))!;
      expect(cleared.backgroundId, isNull);
      expect(cleared.stickyColor, isNull);
      expect(cleared.fontKey, 'caveat');
    },
  );

  test('drawing repository saves JSON, PNG, and a note attachment', () async {
    final AttachmentRepository attachments = AttachmentRepository(
      database.db,
      paths,
    );
    final DrawingRepository repository = DrawingRepository(
      database.db,
      paths,
      attachments,
    );
    final int noteId = await createNote();
    const DrawingDocument document = DrawingDocument(
      elements: <DrawingElement>[
        DrawingElement(
          kind: DrawingElementKind.stroke,
          points: <Offset>[Offset(10, 10), Offset(200, 200)],
        ),
      ],
    );
    final img.Image image = img.Image(width: 300, height: 400);
    img.fill(image, color: img.ColorRgb8(255, 252, 248));
    final Uint8List png = img.encodePng(image);
    final SavedDrawing saved = await repository.save(
      noteId: noteId,
      document: document,
      pngBytes: png,
    );
    expect(saved.drawingId, greaterThan(0));
    expect(await File(paths.resolve(saved.jsonPath)).exists(), isTrue);
    expect(await File(paths.resolve(saved.pngPath)).exists(), isTrue);
    expect(saved.attachment.kind, 'drawing');
    expect((await repository.load(saved.drawingId))!.elements.length, 1);
    expect((await repository.loadForNote(noteId))!.elements.length, 1);
  });

  test(
    'template repository persists custom templates and deletes them',
    () async {
      final TemplateRepository repository = TemplateRepository(
        database.db,
        notes,
      );
      expect(repository.builtins.length, 33);
      final int id = await repository.saveCustom(
        name: 'My structure',
        noteTitle: 'My note',
        contentDelta: NoteDocumentCodec.textDelta('Hello template'),
        plainText: 'Hello template',
      );
      expect(id, greaterThan(0));
      final List<NoteTemplate> custom = await repository.custom();
      expect(custom.length, 1);
      expect(custom.single.name, 'My structure');
      expect(await repository.allTemplates(), hasLength(34));
      await repository.deleteCustom(custom.single.key);
      expect(await repository.custom(), isEmpty);
    },
  );

  test(
    'custom background repository stores, pins, and deletes photos',
    () async {
      final BackgroundRepository repository = BackgroundRepository(
        database.db,
        paths,
      );
      final img.Image image = img.Image(width: 800, height: 1200);
      img.fill(image, color: img.ColorRgb8(240, 220, 200));
      final Uint8List bytes = img.encodePng(image);
      final CustomBackground saved = await repository.saveBytes(
        bytes,
        pinned: true,
        darkVariant: true,
      );
      expect(saved.pinned, isTrue);
      expect(saved.darkVariant, isTrue);
      expect(await File(repository.resolve(saved)).exists(), isTrue);
      expect((await repository.list()).length, 1);

      await repository.update(saved.id, pinned: false);
      expect((await repository.list()).single.pinned, isFalse);
      await repository.delete(saved.id);
      expect(await repository.list(), isEmpty);
      expect(await File(repository.resolve(saved)).exists(), isFalse);
    },
  );
}
