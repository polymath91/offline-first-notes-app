import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/image_processing.dart';

@immutable
class EditedImageResult {
  const EditedImageResult({required this.image, required this.caption});

  final ProcessedImage image;
  final String caption;
}

/// S-27: a compact, original photo editor for rotate, flip, crop, and caption.
class ImageEditorScreen extends StatefulWidget {
  const ImageEditorScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  Uint8List? _bytes;
  Uint8List? _original;
  bool _busy = false;
  String? _error;
  final TextEditingController _caption = TextEditingController();
  int _rotate = 0;
  bool _flipHorizontal = false;
  bool _flipVertical = false;
  Rect? _crop;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final Uint8List bytes = await File(widget.imagePath).readAsBytes();
      final ProcessedImage normalized = await ImageProcessing.normalizeAsync(
        bytes,
      );
      if (mounted) {
        setState(() {
          _original = normalized.bytes;
          _bytes = normalized.bytes;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = '$error');
      }
    }
  }

  Future<void> _apply(Future<ProcessedImage> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final ProcessedImage result = await action();
      if (mounted) {
        setState(() {
          _bytes = result.bytes;
          _busy = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = '$error';
          _busy = false;
        });
      }
    }
  }

  Future<void> _rotateImage() async {
    setState(() => _rotate = (_rotate + 90) % 360);
    await _apply(() async => ImageProcessing.rotate(_bytes!, 90));
  }

  Future<void> _flip({required bool horizontal}) async {
    if (horizontal) {
      setState(() => _flipHorizontal = !_flipHorizontal);
    } else {
      setState(() => _flipVertical = !_flipVertical);
    }
    await _apply(
      () async => ImageProcessing.flip(_bytes!, horizontal: horizontal),
    );
  }

  Future<void> _cropTo(double ratio) async {
    if (_bytes == null) {
      return;
    }
    final img.Image decoded = img.decodeImage(_bytes!)!;
    final int width = decoded.width;
    final int height = decoded.height;
    int cropWidth = width;
    int cropHeight = (width / ratio).round();
    if (cropHeight > height) {
      cropHeight = height;
      cropWidth = (height * ratio).round();
    }
    final int x = (width - cropWidth) ~/ 2;
    final int y = (height - cropHeight) ~/ 2;
    setState(
      () => _crop = Rect.fromLTWH(
        x.toDouble(),
        y.toDouble(),
        cropWidth.toDouble(),
        cropHeight.toDouble(),
      ),
    );
    await _apply(
      () async => ImageProcessing.crop(
        _bytes!,
        x: x,
        y: y,
        width: cropWidth,
        height: cropHeight,
      ),
    );
  }

  Future<void> _applyCaption() async {
    if (_caption.text.trim().isEmpty) {
      return;
    }
    await _apply(
      () async => ImageProcessing.caption(_bytes!, _caption.text.trim()),
    );
  }

  Future<void> _reset() async {
    if (_original == null) {
      return;
    }
    setState(() {
      _bytes = _original;
      _rotate = 0;
      _flipHorizontal = false;
      _flipVertical = false;
      _crop = null;
      _caption.clear();
    });
  }

  void _save() {
    if (_bytes == null) {
      return;
    }
    Navigator.of(context).pop(
      EditedImageResult(
        image: ProcessedImage(
          bytes: _bytes!,
          width: 0,
          height: 0,
          extension: 'webp',
        ),
        caption: _caption.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo editor'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Reset edits',
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          TextButton(
            onPressed: _bytes == null ? null : _save,
            child: const Text('Apply'),
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : _bytes == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: ClipRRect(
                          borderRadius: AppRadius.mdAll,
                          child: Container(
                            color: colors.surfaceLow,
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                Image.memory(_bytes!, fit: BoxFit.contain),
                                if (_busy)
                                  ColoredBox(
                                    color: colors.scrim.withValues(alpha: 0.35),
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceLow,
                        border: Border(
                          top: BorderSide(color: colors.outlineVariant),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: <Widget>[
                                _Action(
                                  icon: Icons.rotate_right_rounded,
                                  label: 'Rotate',
                                  onTap: _rotateImage,
                                ),
                                _Action(
                                  icon: Icons.flip_rounded,
                                  label: 'Flip',
                                  onTap: () => _flip(horizontal: true),
                                ),
                                _Action(
                                  icon: Icons.flip_camera_android_rounded,
                                  label: 'Mirror',
                                  onTap: () => _flip(horizontal: false),
                                ),
                                _Action(
                                  icon: Icons.crop_square_rounded,
                                  label: 'Square',
                                  onTap: () => _cropTo(1),
                                ),
                                _Action(
                                  icon: Icons.crop_16_9_rounded,
                                  label: '16:9',
                                  onTap: () => _cropTo(16 / 9),
                                ),
                                _Action(
                                  icon: Icons.crop_portrait_rounded,
                                  label: '3:4',
                                  onTap: () => _cropTo(3 / 4),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: TextField(
                                  controller: _caption,
                                  decoration: const InputDecoration(
                                    hintText: 'Add a caption',
                                    prefixIcon: Icon(Icons.text_fields_rounded),
                                  ),
                                  onSubmitted: (_) => _applyCaption(),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              OutlinedButton(
                                onPressed: _applyCaption,
                                child: const Text('Add caption'),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _crop == null
                                ? 'Photo stays inside MyNotes storage.'
                                : 'Cropped ${_crop!.width.round()} × ${_crop!.height.round()} px',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: colors.textTertiary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
