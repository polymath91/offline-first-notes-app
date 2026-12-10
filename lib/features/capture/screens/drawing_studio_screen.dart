import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_dialog.dart';
import '../catalog/catalog_models.dart';
import '../catalog/drawing_catalog.dart';
import '../data/drawing_models.dart';
import '../widgets/color_picker_sheet.dart';
import '../widgets/drawing_painter.dart';
import '../widgets/drawing_pickers.dart';

@immutable
class DrawingResult {
  const DrawingResult({required this.document, required this.pngBytes});

  final DrawingDocument document;
  final Uint8List pngBytes;
}

Future<DrawingResult?> openDrawingStudio(
  BuildContext context, {
  DrawingDocument? initial,
  String title = 'Drawing studio',
}) {
  return Navigator.of(context).push<DrawingResult>(
    MaterialPageRoute<DrawingResult>(
      builder: (_) => DrawingStudioScreen(initial: initial, title: title),
    ),
  );
}

enum _Tool { pen, marker, highlighter, eraser, stamp, pan }

class DrawingStudioScreen extends StatefulWidget {
  const DrawingStudioScreen({
    super.key,
    this.initial,
    this.title = 'Drawing studio',
  });

  final DrawingDocument? initial;
  final String title;

  @override
  State<DrawingStudioScreen> createState() => _DrawingStudioScreenState();
}

class _DrawingStudioScreenState extends State<DrawingStudioScreen> {
  late DrawingDocument _document;
  final List<List<DrawingElement>> _undo = <List<DrawingElement>>[];
  final List<List<DrawingElement>> _redo = <List<DrawingElement>>[];

  _Tool _tool = _Tool.pen;
  Color _color = AppPalette.drawingPens.first;
  double _width = 4;
  List<Offset>? _current;
  DrawingElement? _preview;
  DrawingElement? _pendingStamp;
  String? _pendingLabel;

  double _scale = 1;
  Offset _offset = Offset.zero;
  bool _fitted = false;
  double _gestureScale = 1;
  Offset _gestureOffset = Offset.zero;
  Offset _lastFocal = Offset.zero;
  bool _multiTouch = false;
  Size _viewport = Size.zero;

  @override
  void initState() {
    super.initState();
    _document =
        widget.initial ??
        DrawingDocument(
          elements: const <DrawingElement>[],
          canvasWidth: 1200,
          canvasHeight: 1600,
        );
  }

  bool get _canUndo => _undo.isNotEmpty;
  bool get _canRedo => _redo.isNotEmpty;

  void _snapshot() {
    _undo.add(List<DrawingElement>.of(_document.elements));
    if (_undo.length > 100) {
      _undo.removeAt(0);
    }
    _redo.clear();
  }

  void _commit(DrawingElement element) {
    _snapshot();
    setState(() {
      _document = _document.copyWith(
        elements: <DrawingElement>[..._document.elements, element],
      );
      _current = null;
      _preview = null;
      _pendingStamp = null;
      _pendingLabel = null;
      _tool = _tool == _Tool.stamp ? _Tool.pen : _tool;
    });
  }

  void _undoAction() {
    if (_undo.isEmpty) {
      return;
    }
    setState(() {
      _redo.add(List<DrawingElement>.of(_document.elements));
      _document = _document.copyWith(elements: _undo.removeLast());
    });
  }

  void _redoAction() {
    if (_redo.isEmpty) {
      return;
    }
    setState(() {
      _undo.add(List<DrawingElement>.of(_document.elements));
      _document = _document.copyWith(elements: _redo.removeLast());
    });
  }

  void _clear() {
    if (_document.elements.isEmpty) {
      return;
    }
    _snapshot();
    setState(() {
      _document = _document.copyWith(elements: const <DrawingElement>[]);
    });
  }

  Offset _toCanvas(Offset local) {
    return (local - _offset) / _scale;
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureScale = _scale;
    _gestureOffset = _offset;
    _lastFocal = details.localFocalPoint;
    _multiTouch = false;
    if (_tool == _Tool.pan || _tool == _Tool.stamp) {
      return;
    }
    final Offset point = _toCanvas(details.localFocalPoint);
    if (_tool == _Tool.eraser) {
      _eraseAt(point);
      return;
    }
    _current = <Offset>[point];
    _preview = _stroke(_current!);
    setState(() {});
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount > 1) {
      _multiTouch = true;
      _current = null;
      _preview = null;
      final double newScale = (_gestureScale * details.scale).clamp(0.25, 5);
      final Offset focal = details.localFocalPoint;
      final Offset canvasFocal = (_lastFocal - _gestureOffset) / _gestureScale;
      setState(() {
        _scale = newScale;
        _offset = focal - canvasFocal * newScale;
      });
      return;
    }
    if (_tool == _Tool.pan) {
      setState(() => _offset += details.focalPointDelta);
      return;
    }
    if (_multiTouch) {
      return;
    }
    final Offset point = _toCanvas(details.localFocalPoint);
    if (_tool == _Tool.eraser) {
      _eraseAt(point);
      return;
    }
    if (_current == null) {
      return;
    }
    final Offset last = _current!.last;
    if ((point - last).distance < 1.2) {
      return;
    }
    setState(() {
      _current = <Offset>[..._current!, point];
      _preview = _stroke(_current!);
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_current != null && _current!.isNotEmpty) {
      final DrawingElement element = _stroke(_current!);
      _snapshot();
      setState(() {
        _document = _document.copyWith(
          elements: <DrawingElement>[..._document.elements, element],
        );
        _current = null;
        _preview = null;
      });
    }
    _multiTouch = false;
  }

  void _onTapUp(TapUpDetails details) {
    final Offset point = _toCanvas(details.localPosition);
    if (_pendingStamp != null) {
      final DrawingElement template = _pendingStamp!;
      _commit(
        DrawingElement(
          kind: template.kind,
          glyph: template.glyph,
          iconCodePoint: template.iconCodePoint,
          text: template.text,
          color: template.color,
          secondaryColor: template.secondaryColor,
          pattern: template.pattern,
          position: point,
          size: template.size,
          rotation: template.rotation,
          rect: template.rect == null
              ? null
              : Rect.fromCenter(
                  center: point,
                  width: template.rect!.width,
                  height: template.rect!.height,
                ),
        ),
      );
      return;
    }
    if (_tool == _Tool.pen ||
        _tool == _Tool.marker ||
        _tool == _Tool.highlighter) {
      _snapshot();
      setState(() {
        _document = _document.copyWith(
          elements: <DrawingElement>[
            ..._document.elements,
            _stroke(<Offset>[point, point + const Offset(0.1, 0.1)]),
          ],
        );
      });
    }
  }

  DrawingElement _stroke(List<Offset> points) {
    return DrawingElement(
      kind: DrawingElementKind.stroke,
      points: points,
      color: _color,
      width: _width,
      brush: switch (_tool) {
        _Tool.marker => DrawingBrush.marker,
        _Tool.highlighter => DrawingBrush.highlighter,
        _Tool.eraser => DrawingBrush.eraser,
        _ => DrawingBrush.pen,
      },
    );
  }

  void _eraseAt(Offset point) {
    final int index = _document.elements.lastIndexWhere((
      DrawingElement element,
    ) {
      if (element.points.isNotEmpty) {
        for (final Offset candidate in element.points) {
          if ((candidate - point).distance < element.width + 12) {
            return true;
          }
        }
        return false;
      }
      if (element.kind == DrawingElementKind.tape && element.rect != null) {
        return element.rect!.inflate(12).contains(point);
      }
      return (element.position - point).distance < element.size / 2 + 10;
    });
    if (index < 0) {
      return;
    }
    _snapshot();
    setState(() {
      final List<DrawingElement> elements = List<DrawingElement>.of(
        _document.elements,
      )..removeAt(index);
      _document = _document.copyWith(elements: elements);
    });
  }

  Future<void> _pickColor() async {
    final ColorPickerResult? result = await showColorPickerSheet(
      context,
      title: 'Pen color',
      selected: _color,
      allowReset: false,
    );
    if (result != null && !result.reset && mounted) {
      setState(() => _color = result.color);
    }
  }

  Future<void> _pickWidth() async {
    double value = _width;
    final double? result = await showDialog<double>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AppDialog(
              title: 'Pen width',
              icon: Icons.line_weight_rounded,
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(value),
                  child: const Text('Apply'),
                ),
              ],
              scrollable: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('${value.round()} px'),
                  Slider(
                    value: value,
                    min: 1,
                    max: 32,
                    divisions: 31,
                    onChanged: (double v) => setDialogState(() => value = v),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (result != null && mounted) {
      setState(() => _width = result);
    }
  }

  Future<void> _pickBackground() async {
    final DrawingBackground? background = await showDrawingBackgroundPicker(
      context,
      selectedId: _document.backgroundId,
    );
    if (background != null && mounted) {
      setState(() {
        _document = background.id == DrawingCatalog.blank.id
            ? _document.copyWith(clearBackground: true)
            : _document.copyWith(backgroundId: background.id);
      });
    }
  }

  Future<void> _pickSticker() async {
    final StickerItem? sticker = await showStickerPicker(context);
    if (sticker == null || !mounted) {
      return;
    }
    setState(() {
      _tool = _Tool.stamp;
      _pendingStamp = DrawingElement(
        kind: DrawingElementKind.sticker,
        glyph: sticker.glyph,
        position: const Offset(600, 800),
        size: 72,
      );
      _pendingLabel = 'Tap the page to place ${sticker.glyph}';
    });
  }

  Future<void> _pickPattern() async {
    final PatternStamp? pattern = await showPatternPicker(context);
    if (pattern == null || !mounted) {
      return;
    }
    setState(() {
      _tool = _Tool.stamp;
      _pendingStamp = DrawingElement(
        kind: DrawingElementKind.pattern,
        iconCodePoint: pattern.icon.codePoint,
        color: pattern.color.withValues(alpha: pattern.alpha),
        position: const Offset(600, 800),
        size: 96,
      );
      _pendingLabel = 'Tap the page to place a ${pattern.name} stamp';
    });
  }

  Future<void> _pickTape() async {
    final WashiTape? tape = await showTapePicker(context);
    if (tape == null || !mounted) {
      return;
    }
    setState(() {
      _tool = _Tool.stamp;
      _pendingStamp = DrawingElement(
        kind: DrawingElementKind.tape,
        color: tape.colors.first,
        secondaryColor: tape.colors.last,
        pattern: DrawingElementPattern.values[tape.pattern.index],
        position: const Offset(600, 800),
        size: 160,
        rect: const Rect.fromLTWH(0, 0, 320, 80),
      );
      _pendingLabel = 'Tap the page to place ${tape.name}';
    });
  }

  Future<void> _addText() async {
    final TextEditingController controller = TextEditingController();
    final String? text = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Add text',
          icon: Icons.text_fields_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Place'),
            ),
          ],
          scrollable: false,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'A word or a line'),
          ),
        );
      },
    );
    controller.dispose();
    if (text == null || text.isEmpty || !mounted) {
      return;
    }
    setState(() {
      _tool = _Tool.stamp;
      _pendingStamp = DrawingElement(
        kind: DrawingElementKind.text,
        text: text,
        color: _color,
        position: const Offset(600, 800),
        size: 32,
      );
      _pendingLabel = 'Tap the page to place your text';
    });
  }

  Future<void> _save() async {
    final Uint8List png = await _exportPng();
    if (!mounted) {
      return;
    }
    Navigator.of(
      context,
    ).pop(DrawingResult(document: _document, pngBytes: png));
  }

  Future<Uint8List> _exportPng() async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    final int width = _document.canvasWidth.round();
    final int height = _document.canvasHeight.round();
    DrawingPainter(
      _document,
    ).paint(canvas, Size(width.toDouble(), height.toDouble()));
    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(width, height);
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    return data?.buffer.asUint8List() ?? Uint8List(0);
  }

  void _resetView() {
    if (_viewport == Size.zero) {
      return;
    }
    final double sx = _viewport.width / _document.canvasWidth;
    final double sy = _viewport.height / _document.canvasHeight;
    final double scale = math.min(sx, sy) * 0.94;
    setState(() {
      _scale = scale;
      _offset = Offset(
        (_viewport.width - _document.canvasWidth * scale) / 2,
        (_viewport.height - _document.canvasHeight * scale) / 2,
      );
      _fitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(widget.title),
        actions: <Widget>[
          IconButton(
            tooltip: 'Undo',
            onPressed: _canUndo ? _undoAction : null,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: _canRedo ? _redoAction : null,
            icon: const Icon(Icons.redo_rounded),
          ),
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Done'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Column(
        children: <Widget>[
          _buildToolbar(colors),
          if (_pendingLabel != null)
            Container(
              width: double.infinity,
              color: colors.accentTint,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 6,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.touch_app_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _pendingLabel!,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: colors.primary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _pendingStamp = null;
                      _pendingLabel = null;
                      _tool = _Tool.pen;
                    }),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                _viewport = Size(constraints.maxWidth, constraints.maxHeight);
                if (!_fitted && _viewport.width > 0 && _viewport.height > 0) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _resetView();
                    }
                  });
                }
                return ClipRect(
                  child: ColoredBox(
                    color: colors.surfaceContainer,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _onTapUp,
                      onScaleStart: _onScaleStart,
                      onScaleUpdate: _onScaleUpdate,
                      onScaleEnd: _onScaleEnd,
                      child: Transform.translate(
                        offset: _offset,
                        child: Transform.scale(
                          scale: _scale,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: _document.canvasWidth,
                            height: _document.canvasHeight,
                            child: CustomPaint(
                              painter: DrawingPainter(
                                _document,
                                preview: _preview,
                              ),
                              size: Size(
                                _document.canvasWidth,
                                _document.canvasHeight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _buildFooter(colors),
        ],
      ),
    );
  }

  Widget _buildToolbar(AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        child: Row(
          children: <Widget>[
            _ToolChip(
              icon: Icons.edit_rounded,
              label: 'Pen',
              selected: _tool == _Tool.pen,
              onTap: () => setState(() => _tool = _Tool.pen),
            ),
            _ToolChip(
              icon: Icons.brush_rounded,
              label: 'Marker',
              selected: _tool == _Tool.marker,
              onTap: () => setState(() => _tool = _Tool.marker),
            ),
            _ToolChip(
              icon: Icons.border_color_rounded,
              label: 'Highlighter',
              selected: _tool == _Tool.highlighter,
              onTap: () => setState(() => _tool = _Tool.highlighter),
            ),
            _ToolChip(
              icon: Icons.auto_fix_normal_rounded,
              label: 'Eraser',
              selected: _tool == _Tool.eraser,
              onTap: () => setState(() => _tool = _Tool.eraser),
            ),
            _ToolChip(
              icon: Icons.pan_tool_alt_rounded,
              label: 'Pan',
              selected: _tool == _Tool.pan,
              onTap: () => setState(() => _tool = _Tool.pan),
            ),
            const _ToolDivider(),
            _ToolChip(
              icon: Icons.palette_rounded,
              label: 'Color',
              selected: false,
              color: _color,
              onTap: _pickColor,
            ),
            _ToolChip(
              icon: Icons.line_weight_rounded,
              label: '${_width.round()} px',
              selected: false,
              onTap: _pickWidth,
            ),
            _ToolChip(
              icon: Icons.image_outlined,
              label: 'Paper',
              selected: false,
              onTap: _pickBackground,
            ),
            _ToolChip(
              icon: Icons.interests_rounded,
              label: 'Pattern',
              selected: _pendingStamp?.kind == DrawingElementKind.pattern,
              onTap: _pickPattern,
            ),
            _ToolChip(
              icon: Icons.emoji_emotions_outlined,
              label: 'Sticker',
              selected: _pendingStamp?.kind == DrawingElementKind.sticker,
              onTap: _pickSticker,
            ),
            _ToolChip(
              icon: Icons.gradient_rounded,
              label: 'Tape',
              selected: _pendingStamp?.kind == DrawingElementKind.tape,
              onTap: _pickTape,
            ),
            _ToolChip(
              icon: Icons.text_fields_rounded,
              label: 'Text',
              selected: _pendingStamp?.kind == DrawingElementKind.text,
              onTap: _addText,
            ),
            const _ToolDivider(),
            _ToolChip(
              icon: Icons.center_focus_strong_rounded,
              label: 'Fit',
              selected: false,
              onTap: _resetView,
            ),
            _ToolChip(
              icon: Icons.delete_sweep_outlined,
              label: 'Clear',
              selected: false,
              onTap: _clear,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(AppColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.draw_rounded, size: 16, color: colors.textTertiary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${_document.elements.length} objects · ${(_scale * 100).round()}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.textTertiary,
                letterSpacing: 0,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Zoom out',
            onPressed: () => setState(() {
              _scale = (_scale / 1.2).clamp(0.25, 5);
            }),
            icon: const Icon(Icons.zoom_out_rounded, size: 20),
          ),
          IconButton(
            tooltip: 'Zoom in',
            onPressed: () => setState(() {
              _scale = (_scale * 1.2).clamp(0.25, 5);
            }),
            icon: const Icon(Icons.zoom_in_rounded, size: 20),
          ),
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Save drawing'),
          ),
        ],
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected ? colors.accentTintStrong : Colors.transparent,
        borderRadius: AppRadius.smAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.smAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            child: Row(
              children: <Widget>[
                Icon(
                  icon,
                  size: 17,
                  color:
                      color ??
                      (selected ? colors.primary : colors.textSecondary),
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: selected ? colors.primary : colors.textSecondary,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolDivider extends StatelessWidget {
  const _ToolDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: context.colors.outlineVariant,
    );
  }
}
