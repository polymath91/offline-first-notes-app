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
import 'permission_prompt_sheet.dart';

/// S-02 Welcome guide: four pages, skip, back, next, and final start action.
class WelcomeGuideScreen extends ConsumerStatefulWidget {
  const WelcomeGuideScreen({super.key});

  @override
  ConsumerState<WelcomeGuideScreen> createState() => _WelcomeGuideScreenState();
}

class _WelcomeGuideScreenState extends ConsumerState<WelcomeGuideScreen> {
  static const int _pageCount = 4;

  final PageController _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) {
      return;
    }
    setState(() {
      _finishing = true;
    });
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.settings.setOnboardingComplete(true);
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'onboarding_complete');
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _finishing = false;
    });
    await showPermissionPrompts(context);
    if (!mounted) {
      return;
    }
    context.go('/home');
  }

  void _next() {
    if (_index == _pageCount - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOutCubic,
    );
  }

  void _back() {
    if (_index == 0) {
      return;
    }
    _controller.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<_WelcomePageData> pages = <_WelcomePageData>[
      _WelcomePageData(
        title: l10n.welcome1Title,
        body: l10n.welcome1Body,
        art: WelcomeArt.paper,
      ),
      _WelcomePageData(
        title: l10n.welcome2Title,
        body: l10n.welcome2Body,
        art: WelcomeArt.checklist,
      ),
      _WelcomePageData(
        title: l10n.welcome3Title,
        body: l10n.welcome3Body,
        art: WelcomeArt.search,
      ),
      _WelcomePageData(
        title: l10n.welcome4Title,
        body: l10n.welcome4Body,
        art: WelcomeArt.privacy,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width >= 700
                    ? AppSpacing.xxxl
                    : AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const BrandLockup(markSize: 34),
                      const Spacer(),
                      TextButton(
                        onPressed: _finishing ? null : _finish,
                        child: Text(l10n.welcomeSkip),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: pages.length,
                      onPageChanged: (int index) {
                        setState(() {
                          _index = index;
                        });
                      },
                      itemBuilder: (BuildContext context, int index) {
                        return _WelcomePage(data: pages[index]);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (int i = 0; i < pages.length; i++)
                        AnimatedContainer(
                          duration: AppMotion.fast,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _index ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? colors.primary
                                : colors.textHint.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: <Widget>[
                      if (_index > 0)
                        TextButton.icon(
                          onPressed: _back,
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: Text(l10n.welcomeBack),
                        )
                      else
                        const SizedBox(width: 84),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _finishing ? null : _next,
                        icon: _finishing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _index == _pageCount - 1
                                    ? Icons.edit_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                        label: Text(
                          _index == _pageCount - 1
                              ? l10n.welcomeStart
                              : l10n.welcomeNext,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomePageData {
  const _WelcomePageData({
    required this.title,
    required this.body,
    required this.art,
  });

  final String title;
  final String body;
  final WelcomeArt art;
}

enum WelcomeArt { paper, checklist, search, privacy }

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.data});

  final _WelcomePageData data;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final TextTheme text = Theme.of(context).textTheme;
    final bool wide = MediaQuery.sizeOf(context).width >= 720;

    final Widget art = _ArtPanel(art: data.art);
    final Widget copy = Column(
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          data.title,
          textAlign: wide ? TextAlign.start : TextAlign.center,
          style: (wide ? text.displayMedium : text.headlineLarge)?.copyWith(
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          data.body,
          textAlign: wide ? TextAlign.start : TextAlign.center,
          style: text.bodyLarge?.copyWith(
            color: colors.textTertiary,
            height: 1.55,
          ),
        ),
      ],
    );

    if (wide) {
      return Row(
        children: <Widget>[
          Expanded(flex: 5, child: art),
          const SizedBox(width: AppSpacing.xxxl),
          Expanded(flex: 4, child: copy),
        ],
      );
    }
    return Column(
      children: <Widget>[
        Expanded(child: art),
        const SizedBox(height: AppSpacing.lg),
        copy,
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _ArtPanel extends StatelessWidget {
  const _ArtPanel({required this.art});

  final WelcomeArt art;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 380),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceLow,
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _WelcomeArtPainter(
                    art: art,
                    paper: colors.card,
                    ink: colors.ink,
                    primary: colors.primary,
                    tint: colors.primaryContainer,
                    gold: colors.gold,
                    coral: colors.error,
                    green: colors.success,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Flat vector illustration set drawn from scratch for onboarding.
class _WelcomeArtPainter extends CustomPainter {
  const _WelcomeArtPainter({
    required this.art,
    required this.paper,
    required this.ink,
    required this.primary,
    required this.tint,
    required this.gold,
    required this.coral,
    required this.green,
  });

  final WelcomeArt art;
  final Color paper;
  final Color ink;
  final Color primary;
  final Color tint;
  final Color gold;
  final Color coral;
  final Color green;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300, size.height / 300);

    final Paint stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(
      const Offset(150, 150),
      128,
      Paint()..color = tint.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      const Offset(228, 72),
      22,
      Paint()..color = gold.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      const Offset(66, 226),
      13,
      Paint()..color = primary.withValues(alpha: 0.22),
    );

    _drawLeaf(canvas, const Offset(238, 214), 0.9, primary, stroke);

    final RRect card = RRect.fromRectAndRadius(
      const Rect.fromLTWH(76, 74, 148, 158),
      const Radius.circular(14),
    );
    canvas.drawRRect(card, Paint()..color = paper);
    canvas.drawRRect(card, stroke);
    canvas.drawLine(
      const Offset(96, 108),
      const Offset(204, 108),
      Paint()
        ..color = ink.withValues(alpha: 0.28)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    switch (art) {
      case WelcomeArt.paper:
        _drawPaperLines(canvas, ink);
        _drawLeaf(canvas, const Offset(212, 186), 1.4, primary, stroke);
        _drawLeaf(canvas, const Offset(236, 152), 0.9, green, stroke);
        break;
      case WelcomeArt.checklist:
        for (int i = 0; i < 4; i++) {
          final double y = 136 + i * 24;
          final RRect box = RRect.fromRectAndRadius(
            Rect.fromLTWH(96, y - 7, 16, 16),
            const Radius.circular(5),
          );
          canvas.drawRRect(box, Paint()..color = paper);
          canvas.drawRRect(box, stroke..strokeWidth = 1.8);
          if (i < 2) {
            canvas.drawLine(
              Offset(99, y + 1),
              Offset(104, y + 6),
              Paint()
                ..color = green
                ..strokeWidth = 2.2
                ..strokeCap = StrokeCap.round,
            );
            canvas.drawLine(
              Offset(104, y + 6),
              Offset(111, y - 3),
              Paint()
                ..color = green
                ..strokeWidth = 2.2
                ..strokeCap = StrokeCap.round,
            );
          }
          canvas.drawLine(
            Offset(122, y + 1),
            Offset(122 + (i.isEven ? 70 : 50), y + 1),
            Paint()
              ..color = ink.withValues(alpha: 0.22)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round,
          );
        }
        _drawPencil(canvas, stroke);
        break;
      case WelcomeArt.search:
        _drawPaperLines(canvas, ink);
        canvas.drawCircle(
          const Offset(178, 178),
          46,
          Paint()
            ..color = primary.withValues(alpha: 0.14)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          const Offset(172, 172),
          40,
          Paint()
            ..color = paper
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          const Offset(172, 172),
          40,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
        canvas.drawLine(
          const Offset(201, 201),
          const Offset(232, 232),
          Paint()
            ..color = ink
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          const Offset(172, 172),
          19,
          Paint()
            ..color = gold.withValues(alpha: 0.5)
            ..style = PaintingStyle.fill,
        );
        break;
      case WelcomeArt.privacy:
        _drawPaperLines(canvas, ink);
        final Path lock = Path()
          ..moveTo(132, 188)
          ..lineTo(132, 166)
          ..arcToPoint(
            const Offset(168, 166),
            radius: const Radius.circular(18),
            clockwise: true,
          )
          ..lineTo(168, 188);
        canvas.drawPath(
          lock,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
        final RRect body = RRect.fromRectAndRadius(
          const Rect.fromLTWH(116, 184, 68, 56),
          const Radius.circular(12),
        );
        canvas.drawRRect(body, Paint()..color = primary);
        canvas.drawRRect(body, stroke..strokeWidth = 2);
        canvas.drawCircle(const Offset(150, 208), 8, Paint()..color = paper);
        canvas.drawRect(
          const Rect.fromLTWH(147, 212, 6, 14),
          Paint()..color = paper,
        );
        canvas.drawCircle(
          const Offset(226, 224),
          10,
          Paint()..color = green.withValues(alpha: 0.5),
        );
    }

    canvas.restore();
  }

  void _drawPaperLines(Canvas canvas, Color inkColor) {
    for (int i = 0; i < 4; i++) {
      final double y = 136 + i * 22;
      canvas.drawLine(
        Offset(96, y),
        Offset(96 + (i == 3 ? 48 : 104), y),
        Paint()
          ..color = inkColor.withValues(alpha: 0.18)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double scale,
    Color color,
    Paint stroke,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.55);
    canvas.scale(scale);
    final Path leaf = Path()
      ..moveTo(0, -26)
      ..quadraticBezierTo(28, -10, 0, 30)
      ..quadraticBezierTo(-28, -10, 0, -26)
      ..close();
    canvas.drawPath(leaf, Paint()..color = color.withValues(alpha: 0.85));
    canvas.drawPath(
      leaf,
      Paint()
        ..color = ink.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();
  }

  void _drawPencil(Canvas canvas, Paint stroke) {
    canvas.save();
    canvas.translate(214, 210);
    canvas.rotate(0.7);
    final RRect body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-8, -46, 16, 64),
      const Radius.circular(4),
    );
    canvas.drawRRect(body, Paint()..color = gold);
    canvas.drawRRect(body, stroke..strokeWidth = 1.8);
    final Path tip = Path()
      ..moveTo(-8, 18)
      ..lineTo(8, 18)
      ..lineTo(0, 34)
      ..close();
    canvas.drawPath(tip, Paint()..color = coral);
    canvas.drawPath(
      tip,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WelcomeArtPainter oldDelegate) {
    return oldDelegate.art != art ||
        oldDelegate.paper != paper ||
        oldDelegate.ink != ink ||
        oldDelegate.primary != primary ||
        oldDelegate.tint != tint;
  }
}
