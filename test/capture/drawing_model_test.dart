import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:easynotes_clone/features/capture/data/drawing_models.dart';
import 'package:easynotes_clone/features/capture/data/image_processing.dart';
import 'package:easynotes_clone/features/capture/widgets/drawing_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('drawing documents round-trip every element kind', () {
    const DrawingDocument document = DrawingDocument(
      backgroundId: 20001,
      elements: <DrawingElement>[
        DrawingElement(
          kind: DrawingElementKind.stroke,
          points: <Offset>[Offset(10, 10), Offset(30, 40)],
          color: Color(0xFFEA4B41),
          width: 5,
          brush: DrawingBrush.marker,
        ),
        DrawingElement(
          kind: DrawingElementKind.sticker,
          glyph: '⭐',
          position: Offset(40, 60),
          size: 64,
        ),
        DrawingElement(
          kind: DrawingElementKind.tape,
          color: Color(0xFFFFCCCC),
          secondaryColor: Color(0xFF99CCFF),
          pattern: DrawingElementPattern.stripes,
          rect: Rect.fromLTWH(10, 20, 200, 60),
        ),
        DrawingElement(
          kind: DrawingElementKind.text,
          text: 'A note',
          position: Offset(20, 30),
          size: 28,
        ),
        DrawingElement(
          kind: DrawingElementKind.pattern,
          iconCodePoint: 0xe87d,
          color: Color(0x33149EFE),
          position: Offset(5, 6),
          size: 80,
        ),
      ],
    );

    final DrawingDocument decoded = DrawingDocument.decode(document.encode());
    expect(decoded.elements.length, 5);
    expect(decoded.backgroundId, 20001);
    expect(decoded.elements[0].brush, DrawingBrush.marker);
    expect(decoded.elements[0].points.last, const Offset(30, 40));
    expect(decoded.elements[1].glyph, '⭐');
    expect(decoded.elements[2].pattern, DrawingElementPattern.stripes);
    expect(decoded.elements[2].rect, const Rect.fromLTWH(10, 20, 200, 60));
    expect(decoded.elements[3].text, 'A note');
    expect(decoded.elements[4].iconCodePoint, 0xe87d);
  });

  test('invalid drawing JSON falls back to an empty document', () {
    expect(DrawingDocument.decode('not-json').isEmpty, isTrue);
    expect(DrawingDocument.decode(null).isEmpty, isTrue);
  });

  test('content bounds include points, stamps, and padding', () {
    const DrawingDocument document = DrawingDocument(
      canvasWidth: 1000,
      canvasHeight: 1000,
      elements: <DrawingElement>[
        DrawingElement(
          kind: DrawingElementKind.stroke,
          points: <Offset>[Offset(100, 120), Offset(300, 260)],
        ),
        DrawingElement(
          kind: DrawingElementKind.sticker,
          glyph: '✅',
          position: Offset(400, 400),
          size: 60,
        ),
      ],
    );
    final Rect bounds = document.contentBounds;
    expect(bounds.left, lessThan(100));
    expect(bounds.top, lessThan(120));
    expect(bounds.right, greaterThan(430));
    expect(bounds.bottom, greaterThan(430));
  });

  test('drawing painter renders a picture without throwing', () async {
    const DrawingDocument document = DrawingDocument(
      elements: <DrawingElement>[
        DrawingElement(
          kind: DrawingElementKind.stroke,
          points: <Offset>[Offset(20, 20), Offset(120, 160)],
        ),
        DrawingElement(
          kind: DrawingElementKind.text,
          text: 'Hello',
          position: Offset(80, 100),
          size: 24,
        ),
      ],
    );
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    DrawingPainter(document).paint(canvas, const Size(400, 500));
    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(400, 500);
    final ByteData? bytes = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    expect(bytes, isNotNull);
    expect(bytes!.lengthInBytes, greaterThan(100));
    image.dispose();
  });

  group('image processing', () {
    img.Image sample() {
      final img.Image image = img.Image(width: 120, height: 80);
      img.fill(image, color: img.ColorRgb8(30, 120, 220));
      return image;
    }

    test('normalize orients, resizes, and encodes WebP', () async {
      final ProcessedImage result = await ImageProcessing.normalizeAsync(
        img.encodePng(sample()),
        maxDimension: 60,
      );
      expect(result.extension, 'webp');
      expect(result.width, lessThanOrEqualTo(60));
      expect(result.height, lessThanOrEqualTo(60));
      expect(result.bytes, isNotEmpty);
    });

    test('rotate, flip, crop, and caption preserve a decodable image', () {
      final Uint8List png = img.encodePng(sample());
      ProcessedImage result = ImageProcessing.rotate(png, 90);
      expect(result.width, 80);
      expect(result.height, 120);
      result = ImageProcessing.flip(result.bytes, horizontal: true);
      result = ImageProcessing.crop(
        result.bytes,
        x: 10,
        y: 10,
        width: 40,
        height: 40,
      );
      expect(result.width, 40);
      result = ImageProcessing.caption(result.bytes, 'Caption');
      expect(img.decodeImage(result.bytes), isNotNull);
    });
  });
}
