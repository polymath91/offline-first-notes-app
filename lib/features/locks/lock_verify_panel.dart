import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/security/lock_hasher.dart';
import '../../core/security/lock_models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'lock_widgets.dart';

/// Method-specific verification surface shared by the full-screen app lock and
/// the note/category unlock dialogs.
class LockVerifyPanel extends StatefulWidget {
  const LockVerifyPanel({
    super.key,
    required this.method,
    required this.onSubmit,
    required this.onSuccess,
    this.title = 'Welcome back',
    this.subtitle = 'Enter your secret to continue.',
    this.biometricEnabled = false,
    this.onBiometric,
    this.onForgot,
    this.onCancel,
    this.compact = false,
  });

  final LockMethod method;
  final Future<LockVerification> Function(String secret) onSubmit;
  final VoidCallback onSuccess;
  final String title;
  final String subtitle;
  final bool biometricEnabled;
  final Future<bool> Function()? onBiometric;
  final VoidCallback? onForgot;
  final VoidCallback? onCancel;
  final bool compact;

  @override
  State<LockVerifyPanel> createState() => _LockVerifyPanelState();
}

class _LockVerifyPanelState extends State<LockVerifyPanel> {
  final TextEditingController _password = TextEditingController();
  String _pin = '';
  String? _error;
  bool _busy = false;
  int _secondsRemaining = 0;
  Timer? _timer;

  @override
  void dispose() {
    _password.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submit(String secret) async {
    if (_busy || _secondsRemaining > 0) {
      return;
    }
    if (secret.trim().isEmpty) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final LockVerification result = await widget.onSubmit(secret);
    if (!mounted) {
      return;
    }
    if (result.isSuccess) {
      setState(() => _busy = false);
      widget.onSuccess();
      return;
    }
    if (result.isLockedOut) {
      _startCountdown(result.retryAfter);
    }
    setState(() {
      _busy = false;
      _error = result.message;
    });
  }

  void _startCountdown(Duration duration) {
    _timer?.cancel();
    _secondsRemaining = duration.inSeconds < 1 ? 1 : duration.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsRemaining = _secondsRemaining <= 1 ? 0 : _secondsRemaining - 1;
        if (_secondsRemaining == 0) {
          _error = null;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _biometric() async {
    final Future<bool> Function()? handler = widget.onBiometric;
    if (handler == null || _busy) {
      return;
    }
    final bool ok = await handler();
    if (ok && mounted) {
      widget.onSuccess();
    }
  }

  void _onPinDigit(int digit) {
    if (_busy || _secondsRemaining > 0 || _pin.length >= 8) {
      return;
    }
    setState(() {
      _pin = '$_pin$digit';
      _error = null;
    });
    if (_pin.length == 8) {
      _submit(_pin);
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Widget input = switch (widget.method) {
      LockMethod.pin => _pinInput(context),
      LockMethod.pattern => _patternInput(),
      LockMethod.password => _passwordInput(),
      LockMethod.biometric => const SizedBox.shrink(),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.onCancel != null)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Close',
              onPressed: widget.onCancel,
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        LockEmblem(size: widget.compact ? 52 : 76),
        const SizedBox(height: AppSpacing.lg),
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.subtitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: colors.textTertiary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        input,
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.md),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          LockMessage(
            message: _secondsRemaining > 0
                ? 'Too many attempts. Try again in ${_secondsRemaining}s.'
                : (_error ?? ''),
          ),
        if (widget.onBiometric != null && widget.biometricEnabled) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          TextButton.icon(
            onPressed: _biometric,
            icon: const Icon(Icons.fingerprint_rounded),
            label: const Text('Use fingerprint or face'),
          ),
        ],
        if (widget.onForgot != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: widget.onForgot,
            child: const Text('Forgot your secret?'),
          ),
        ],
      ],
    );
  }

  Widget _pinInput(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PinDots(length: _pin.length, error: _error != null),
        const SizedBox(height: AppSpacing.lg),
        PinPad(
          onDigit: _onPinDigit,
          onBackspace: _onBackspace,
          biometricEnabled: widget.biometricEnabled,
          onBiometric: widget.onBiometric == null ? null : _biometric,
          enabled: _secondsRemaining == 0 && !_busy,
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: 220,
          child: FilledButton(
            onPressed: _pin.length >= 4 && _secondsRemaining == 0 && !_busy
                ? () => _submit(_pin)
                : null,
            child: const Text('Unlock'),
          ),
        ),
      ],
    );
  }

  Widget _patternInput() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PatternPad(
          size: widget.compact ? 210 : 270,
          enabled: _secondsRemaining == 0 && !_busy,
          error: _error != null,
          onCompleted: (List<int> dots) {
            if (!LockHasher.isValidPattern(dots)) {
              setState(() => _error = 'Connect at least 4 dots.');
              return;
            }
            _submit(LockHasher.patternSecret(dots));
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Draw your pattern',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: context.colors.textHint,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  Widget _passwordInput() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TextField(
          controller: _password,
          autofocus: !widget.compact,
          obscureText: true,
          enabled: _secondsRemaining == 0 && !_busy,
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.password_rounded),
          ),
          onSubmitted: (String value) => _submit(value),
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: 220,
          child: FilledButton(
            onPressed: _secondsRemaining == 0 && !_busy
                ? () => _submit(_password.text)
                : null,
            child: const Text('Unlock'),
          ),
        ),
      ],
    );
  }
}
