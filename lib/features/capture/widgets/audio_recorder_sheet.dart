import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';

@immutable
class RecordedAudio {
  const RecordedAudio({required this.path, required this.durationMs});

  final String path;
  final int durationMs;
}

Future<RecordedAudio?> showAudioRecorderSheet(BuildContext context) {
  return showAppSheet<RecordedAudio>(
    context: context,
    dismissible: false,
    builder: (BuildContext sheetContext) => const _AudioRecorderSheet(),
  );
}

class _AudioRecorderSheet extends StatefulWidget {
  const _AudioRecorderSheet();

  @override
  State<_AudioRecorderSheet> createState() => _AudioRecorderSheetState();
}

class _AudioRecorderSheetState extends State<_AudioRecorderSheet> {
  final AudioRecorder _recorder = AudioRecorder();
  final List<double> _levels = <double>[];
  StreamSubscription<Amplitude>? _amplitude;
  Timer? _ticker;

  String? _path;
  bool _recording = false;
  bool _paused = false;
  bool _finishing = false;
  bool _permissionDenied = false;
  Duration _elapsed = Duration.zero;
  DateTime _startedAt = DateTime.now();
  Duration _pausedFor = Duration.zero;
  DateTime? _pausedAt;

  static const Duration _cap = Duration(hours: 1);

  @override
  void dispose() {
    _ticker?.cancel();
    _amplitude?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_recording && _paused) {
      await _recorder.resume();
      _pausedAt = null;
      setState(() => _paused = false);
      _startTicker();
      _listenAmplitude();
      return;
    }
    final Directory temp = await getTemporaryDirectory();
    final String path = p.join(
      temp.path,
      'mynotes-recording-${const Uuid().v4()}.m4a',
    );
    try {
      final bool allowed = await _recorder.hasPermission(request: true);
      if (!allowed) {
        if (mounted) {
          setState(() => _permissionDenied = true);
        }
        return;
      }
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: path,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _path = path;
        _recording = true;
        _paused = false;
        _permissionDenied = false;
        _elapsed = Duration.zero;
        _startedAt = DateTime.now();
        _pausedFor = Duration.zero;
        _levels.clear();
      });
      _startTicker();
      _listenAmplitude();
    } on Object {
      if (mounted) {
        setState(() => _permissionDenied = true);
      }
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (Timer timer) {
      if (!mounted) {
        return;
      }
      if (_paused) {
        return;
      }
      final Duration elapsed =
          DateTime.now().difference(_startedAt) - _pausedFor;
      setState(() => _elapsed = elapsed > _cap ? _cap : elapsed);
      if (elapsed >= _cap) {
        _finish();
      }
    });
  }

  void _listenAmplitude() {
    _amplitude?.cancel();
    _amplitude = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 80))
        .listen((Amplitude amplitude) {
          if (!mounted) {
            return;
          }
          final double normalized = (amplitude.current + 60).clamp(0, 60) / 60;
          setState(() {
            _levels.add(normalized);
            if (_levels.length > 64) {
              _levels.removeAt(0);
            }
          });
        });
  }

  Future<void> _pause() async {
    if (!_recording || _paused) {
      return;
    }
    await _recorder.pause();
    _pausedAt = DateTime.now();
    setState(() => _paused = true);
  }

  Future<void> _finish() async {
    if (_finishing || !_recording) {
      return;
    }
    _finishing = true;
    _ticker?.cancel();
    _amplitude?.cancel();
    final String? path = await _recorder.stop();
    final Duration duration = _paused && _pausedAt != null
        ? _pausedAt!.difference(_startedAt) - _pausedFor
        : DateTime.now().difference(_startedAt) - _pausedFor;
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(
      path == null || duration.inMilliseconds < 350
          ? null
          : RecordedAudio(path: path, durationMs: duration.inMilliseconds),
    );
  }

  Future<void> _cancel() async {
    _ticker?.cancel();
    _amplitude?.cancel();
    try {
      if (await _recorder.isRecording()) {
        await _recorder.cancel();
      }
    } on Object {
      // The platform may already be stopped.
    }
    if (_path != null) {
      final File file = File(_path!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final String time =
        '${_elapsed.inMinutes.toString().padLeft(2, '0')}:${(_elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.md,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.mic_rounded,
                color: _recording ? colors.danger : colors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _permissionDenied
                      ? 'Microphone access is needed'
                      : _recording
                      ? 'Recording voice note'
                      : 'Voice note',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          if (_permissionDenied)
            Text(
              'Allow the microphone in system settings, then try again. Recordings stay on this device.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
                height: 1.5,
              ),
            )
          else ...<Widget>[
            Container(
              height: 88,
              decoration: BoxDecoration(
                color: colors.surfaceLow,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: colors.outlineVariant),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: CustomPaint(
                painter: WaveformPainter(
                  levels: _levels,
                  color: _paused ? colors.textHint : colors.primary,
                ),
                size: Size.infinite,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              time,
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                color: colors.textPrimary,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _paused
                  ? 'Paused'
                  : _recording
                  ? 'Up to one hour. Audio stays in app storage.'
                  : 'Record a thought before it disappears.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _recording
                    ? _cancel
                    : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: Text(_recording ? 'Cancel' : 'Close'),
              ),
              if (!_permissionDenied)
                if (!_recording)
                  FilledButton.icon(
                    onPressed: _start,
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Start recording'),
                  )
                else ...<Widget>[
                  FilledButton.tonalIcon(
                    onPressed: _paused ? _start : _pause,
                    icon: Icon(
                      _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    ),
                    label: Text(_paused ? 'Resume' : 'Pause'),
                  ),
                  FilledButton.icon(
                    onPressed: _finish,
                    icon: const Icon(Icons.stop_rounded),
                    label: const Text('Finish'),
                  ),
                ],
            ],
          ),
        ],
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  WaveformPainter({required this.levels, required this.color});

  final List<double> levels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    if (levels.isEmpty) {
      final Paint guide = Paint()
        ..color = color.withValues(alpha: 0.18)
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        guide,
      );
      return;
    }
    final double step = size.width / math.max(levels.length, 1);
    for (int i = 0; i < levels.length; i++) {
      final double height = (levels[i] * size.height * 0.8).clamp(
        4,
        size.height,
      );
      final double x = i * step + step / 2;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.levels != levels || oldDelegate.color != color;
  }
}
