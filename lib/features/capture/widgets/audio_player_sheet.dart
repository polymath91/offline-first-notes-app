import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import 'audio_recorder_sheet.dart';

Future<void> showAudioPlayerSheet(
  BuildContext context, {
  required String path,
  required String title,
  Future<void> Function()? onDelete,
}) {
  return showAppSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) =>
        _AudioPlayerSheet(path: path, title: title, onDelete: onDelete),
  );
}

class _AudioPlayerSheet extends StatefulWidget {
  const _AudioPlayerSheet({
    required this.path,
    required this.title,
    this.onDelete,
  });

  final String path;
  final String title;
  final Future<void> Function()? onDelete;

  @override
  State<_AudioPlayerSheet> createState() => _AudioPlayerSheetState();
}

class _AudioPlayerSheetState extends State<_AudioPlayerSheet> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _playing = false;
  bool _loaded = false;
  double _speed = 1;

  @override
  void initState() {
    super.initState();
    _subscriptions.add(
      _player.onDurationChanged.listen((Duration value) {
        if (mounted) {
          setState(() {
            _duration = value;
            _loaded = true;
          });
        }
      }),
    );
    _subscriptions.add(
      _player.onPositionChanged.listen((Duration value) {
        if (mounted) {
          setState(() => _position = value);
        }
      }),
    );
    _subscriptions.add(
      _player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _playing = false;
            _position = Duration.zero;
          });
        }
      }),
    );
    _load();
  }

  Future<void> _load() async {
    try {
      final File file = File(widget.path);
      if (!await file.exists()) {
        return;
      }
      await _player.setSource(DeviceFileSource(widget.path));
      if (mounted) {
        setState(() => _loaded = true);
      }
    } on Object {
      if (mounted) {
        setState(() => _loaded = false);
      }
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
      if (mounted) {
        setState(() => _playing = false);
      }
      return;
    }
    if (_position >= _duration && _duration > Duration.zero) {
      await _player.seek(Duration.zero);
    }
    await _player.resume();
    if (mounted) {
      setState(() => _playing = true);
    }
  }

  Future<void> _seek(double value) async {
    final Duration target = Duration(milliseconds: value.round());
    await _player.seek(target);
    if (mounted) {
      setState(() => _position = target);
    }
  }

  Future<void> _setSpeed(double value) async {
    await _player.setPlaybackRate(value);
    if (mounted) {
      setState(() => _speed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final double max = _duration.inMilliseconds.toDouble().clamp(1, 3600000);
    final double value = _position.inMilliseconds.toDouble().clamp(0, max);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.md,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(Icons.graphic_eq_rounded, color: colors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      _loaded ? 'Audio attachment' : 'Preparing audio…',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            height: 72,
            decoration: BoxDecoration(
              color: colors.surfaceLow,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: CustomPaint(
              painter: WaveformPainter(
                levels: const <double>[
                  0.3,
                  0.6,
                  0.4,
                  0.8,
                  0.5,
                  0.7,
                  0.35,
                  0.9,
                  0.45,
                  0.65,
                  0.3,
                  0.75,
                  0.5,
                  0.6,
                ],
                color: colors.primary,
              ),
              size: Size.infinite,
            ),
          ),
          Slider(value: value, max: max, onChanged: _loaded ? _seek : null),
          Row(
            children: <Widget>[
              Text(
                _format(_position),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.textTertiary,
                  letterSpacing: 0,
                ),
              ),
              const Spacer(),
              Text(
                _format(_duration),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.textTertiary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              IconButton.filled(
                tooltip: _playing ? 'Pause' : 'Play',
                onPressed: _loaded ? _toggle : null,
                icon: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      for (final double speed in <double>[
                        0.75,
                        1,
                        1.25,
                        1.5,
                        2,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ChoiceChip(
                            label: Text('${speed}x'),
                            selected: _speed == speed,
                            onSelected: (_) => _setSpeed(speed),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (widget.onDelete != null)
                TextButton.icon(
                  onPressed: () async {
                    await widget.onDelete!();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Delete'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _format(Duration value) {
    final int minutes = value.inMinutes;
    final int seconds = value.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
