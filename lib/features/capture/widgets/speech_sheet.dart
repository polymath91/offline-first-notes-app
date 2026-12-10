import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';

Future<String?> showSpeechToTextSheet(BuildContext context) {
  return showAppSheet<String>(
    context: context,
    builder: (BuildContext sheetContext) => const _SpeechSheet(),
  );
}

class _SpeechSheet extends StatefulWidget {
  const _SpeechSheet();

  @override
  State<_SpeechSheet> createState() => _SpeechSheetState();
}

class _SpeechSheetState extends State<_SpeechSheet> {
  final SpeechToText _speech = SpeechToText();
  List<LocaleName> _locales = const <LocaleName>[];
  LocaleName? _locale;
  String _transcript = '';
  String _status = 'Preparing the microphone…';
  bool _available = false;
  bool _listening = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final bool available = await _speech.initialize(
        onError: (SpeechRecognitionError error) {
          if (!mounted) {
            return;
          }
          setState(() {
            _listening = false;
            _busy = false;
            _status = error.errorMsg;
          });
        },
        onStatus: (String status) {
          if (!mounted) {
            return;
          }
          setState(() {
            if (status == 'done' || status == 'notListening') {
              _listening = false;
              _busy = false;
            }
          });
        },
      );
      if (!available) {
        if (mounted) {
          setState(() {
            _available = false;
            _status =
                'Speech recognition is not available on this device. Install a platform recognizer or try another device.';
          });
        }
        return;
      }
      final List<LocaleName> locales = await _speech.locales();
      if (mounted) {
        setState(() {
          _available = true;
          _locales = locales;
          _locale = locales.isEmpty ? null : locales.first;
          _status = 'Tap the microphone and start speaking.';
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _available = false;
          _status = 'Speech recognition could not start: $error';
        });
      }
    }
  }

  Future<void> _toggle() async {
    if (_busy) {
      return;
    }
    if (_listening) {
      await _stop();
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Listening…';
    });
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          if (!mounted) {
            return;
          }
          setState(() {
            _transcript = result.recognizedWords;
            if (result.finalResult) {
              _listening = false;
              _busy = false;
              _status = 'Finished. Review the text before inserting it.';
            }
          });
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(minutes: 5),
          pauseFor: const Duration(seconds: 8),
          localeId: _locale?.localeId,
        ),
      );
      if (mounted) {
        setState(() {
          _listening = true;
          _busy = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _listening = false;
          _busy = false;
          _status = 'Could not listen: $error';
        });
      }
    }
  }

  Future<void> _stop() async {
    try {
      await _speech.stop();
    } on Object {
      // A recognizer may already have stopped on its own.
    }
    if (mounted) {
      setState(() {
        _listening = false;
        _busy = false;
        _status = _transcript.isEmpty
            ? 'Nothing was recognized. Try again.'
            : 'Review the text, then insert it.';
      });
    }
  }

  Future<void> _cancel() async {
    try {
      await _speech.cancel();
    } on Object {
      // Ignore.
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _finish() async {
    await _stop();
    if (mounted) {
      Navigator.of(
        context,
      ).pop(_transcript.trim().isEmpty ? null : _transcript.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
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
              Expanded(
                child: Text(
                  'Speech to text',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: _cancel,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_locales.isNotEmpty)
            DropdownButtonFormField<LocaleName>(
              initialValue: _locale,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Language',
                prefixIcon: Icon(Icons.language_rounded),
              ),
              items: <DropdownMenuItem<LocaleName>>[
                for (final LocaleName locale in _locales)
                  DropdownMenuItem<LocaleName>(
                    value: locale,
                    child: Text(locale.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _listening
                  ? null
                  : (LocaleName? value) => setState(() => _locale = value),
            ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 140),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceLow,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Text(
              _transcript.isEmpty ? _status : _transcript,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: _transcript.isEmpty
                    ? colors.textTertiary
                    : colors.textPrimary,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              FilledButton.icon(
                onPressed: _available && !_busy ? _toggle : null,
                icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
                label: Text(_listening ? 'Stop listening' : 'Start listening'),
              ),
              const Spacer(),
              TextButton(
                onPressed: _transcript.trim().isEmpty ? null : _finish,
                child: const Text('Insert text'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _status,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textTertiary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Recognition is provided by the platform. Offline support depends on the language pack installed on your device.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textHint,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
