import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/storage/error_log.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/error_state.dart';

/// S-01 Splash: warm paper, drifting leaves, brand lockup, first-run handoff.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final bool _reduceMotion;
  bool _animationDone = false;
  bool _navigated = false;
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    _controller = AnimationController(vsync: this, duration: AppMotion.splash);
    _controller.addStatusListener(_handleAnimationStatus);
    if (_reduceMotion) {
      _controller.value = 1;
      _animationDone = true;
    } else {
      _controller.forward();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _animationDone = true;
      _maybeNavigate();
    }
  }

  Future<void> _boot() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _onboardingComplete = bootstrap.onboardingComplete;
      });
      _maybeNavigate();
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'splash_bootstrap');
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _errorMessage = 'MyNotes could not open its local library.';
      });
    }
  }

  bool? _onboardingComplete;

  void _maybeNavigate() {
    if (_navigated || !_animationDone || _onboardingComplete == null) {
      return;
    }
    _navigated = true;
    final bool complete = _onboardingComplete!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.go(complete ? '/home' : '/welcome');
    });
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.2, -1.1),
                radius: 1.4,
                colors: <Color>[
                  colors.primary.withValues(alpha: 0.10),
                  colors.background,
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) {
              return CustomPaint(
                painter: _SplashPainter(
                  progress: _controller.value,
                  primary: colors.primary,
                  gold: colors.gold,
                  coral: colors.error,
                  ink: colors.ink,
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                children: <Widget>[
                  const Spacer(),
                  FadeTransition(
                    opacity: CurvedAnimation(
                      parent: _controller,
                      curve: const Interval(
                        0,
                        0.55,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    child: BrandLockup(
                      vertical: true,
                      markSize: 64,
                      showTagline: false,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.appTagline,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  if (_errorMessage != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: ErrorState(
                        message: _errorMessage!,
                        onRetry: () {
                          ref.invalidate(appBootstrapProvider);
                          _boot();
                        },
                      ),
                    )
                  else
                    SizedBox(
                      height: AppSpacing.xxl,
                      child: _loading
                          ? Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.primary.withValues(alpha: 0.7),
                                ),
                              ),
                            )
                          : null,
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'v1.0.0',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textHint,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hand-drawn leaves and paper sheets drifting on two parallax layers.
class _SplashPainter extends CustomPainter {
  const _SplashPainter({
    required this.progress,
    required this.primary,
    required this.gold,
    required this.coral,
    required this.ink,
  });

  final double progress;
  final Color primary;
  final Color gold;
  final Color coral;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    _drawLeaf(
      canvas,
      size,
      base: Offset(size.width * 0.16, size.height * 0.24),
      drift: Offset(18 * t, -26 * t),
      scale: 1.0,
      color: primary.withValues(alpha: 0.16 * t),
      rotation: -0.5 + 0.16 * t,
    );
    _drawLeaf(
      canvas,
      size,
      base: Offset(size.width * 0.84, size.height * 0.30),
      drift: Offset(-24 * t, 20 * t),
      scale: 0.8,
      color: gold.withValues(alpha: 0.18 * t),
      rotation: 0.7 - 0.2 * t,
    );
    _drawLeaf(
      canvas,
      size,
      base: Offset(size.width * 0.78, size.height * 0.76),
      drift: Offset(-14 * t, -18 * t),
      scale: 1.15,
      color: primary.withValues(alpha: 0.12 * t),
      rotation: 1.9 + 0.2 * t,
    );
    _drawPaper(
      canvas,
      size,
      center: Offset(size.width * 0.22, size.height * 0.78),
      drift: Offset(10 * t, -14 * t),
      rotation: -0.18 + 0.08 * t,
      color: coral.withValues(alpha: 0.08 * t),
      ink: ink.withValues(alpha: 0.12 * t),
      unit: size.shortestSide * 0.09,
    );
    _drawPaper(
      canvas,
      size,
      center: Offset(size.width * 0.62, size.height * 0.16),
      drift: Offset(-8 * t, 10 * t),
      rotation: 0.24 - 0.06 * t,
      color: gold.withValues(alpha: 0.10 * t),
      ink: ink.withValues(alpha: 0.10 * t),
      unit: size.shortestSide * 0.07,
    );
  }

  void _drawLeaf(
    Canvas canvas,
    Size size, {
    required Offset base,
    required Offset drift,
    required double scale,
    required Color color,
    required double rotation,
  }) {
    canvas.save();
    canvas.translate(base.dx + drift.dx, base.dy + drift.dy);
    canvas.rotate(rotation);
    final double unit = size.shortestSide * 0.12 * scale;
    final Path path = Path()
      ..moveTo(0, -unit * 0.5)
      ..quadraticBezierTo(unit * 0.72, -unit * 0.22, 0, unit * 0.6)
      ..quadraticBezierTo(-unit * 0.72, -unit * 0.22, 0, -unit * 0.5)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  void _drawPaper(
    Canvas canvas,
    Size size, {
    required Offset center,
    required Offset drift,
    required double rotation,
    required Color color,
    required Color ink,
    required double unit,
  }) {
    canvas.save();
    canvas.translate(center.dx + drift.dx, center.dy + drift.dy);
    canvas.rotate(rotation);
    final Rect rect = Rect.fromCenter(
      center: Offset.zero,
      width: unit * 1.5,
      height: unit * 1.9,
    );
    final RRect rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(unit * 0.12),
    );
    canvas.drawRRect(rrect, Paint()..color = color);
    final Paint line = Paint()
      ..color = ink
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final double y = rect.top + unit * (0.6 + i * 0.36);
      canvas.drawLine(
        Offset(rect.left + unit * 0.22, y),
        Offset(rect.right - unit * 0.22, y),
        line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.gold != gold ||
        oldDelegate.coral != coral ||
        oldDelegate.ink != ink;
  }
}
