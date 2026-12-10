import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import 'widget_models.dart';
import 'widget_preview.dart';
import 'widget_style_catalog.dart';

/// S-41 three-step illustrated guide with device-specific placement notes.
class WidgetTutorialScreen extends StatefulWidget {
  const WidgetTutorialScreen({super.key});

  @override
  State<WidgetTutorialScreen> createState() => _WidgetTutorialScreenState();
}

class _WidgetTutorialScreenState extends State<WidgetTutorialScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _placementCopy {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'On iPhone or iPad: touch and hold the Home Screen, tap Edit, then Add Widget. Search for MyNotes.';
    }
    return 'On Android: touch and hold an empty spot on your Home Screen, choose Widgets, then open the MyNotes section.';
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final List<_TutorialStepData> steps = <_TutorialStepData>[
      _TutorialStepData(
        title: 'Make a little room',
        body:
            'Find an empty spot on your home screen. The best widgets are the ones you see without opening anything.',
        illustration: _Illustration.hand,
      ),
      _TutorialStepData(
        title: 'Pick MyNotes',
        body: _placementCopy,
        illustration: _Illustration.grid,
      ),
      _TutorialStepData(
        title: 'Choose a note, then a style',
        body:
            'Select a note or category in MyNotes, preview the style, and place it. Every style and size is free.',
        illustration: _Illustration.preview,
      ),
    ];
    final _TutorialStepData step = steps[_index];

    return Scaffold(
      appBar: AppBar(title: const Text('Widget guide')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: steps.length,
                    onPageChanged: (int index) =>
                        setState(() => _index = index),
                    itemBuilder: (BuildContext context, int index) {
                      return _TutorialPage(data: steps[index]);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xxl,
                    AppSpacing.sm,
                    AppSpacing.xxl,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          for (int i = 0; i < steps.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _index ? 22 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? colors.primary
                                    : colors.outline,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        children: <Widget>[
                          if (_index > 0)
                            OutlinedButton(
                              onPressed: () {
                                _controller.previousPage(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                              child: const Text('Back'),
                            ),
                          if (_index > 0) const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _index == steps.length - 1
                                ? FilledButton.icon(
                                    onPressed: () =>
                                        Navigator.of(context).pop(true),
                                    icon: const Icon(
                                      Icons.widgets_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Design a widget'),
                                  )
                                : FilledButton(
                                    onPressed: () {
                                      _controller.nextPage(
                                        duration: const Duration(
                                          milliseconds: 260,
                                        ),
                                        curve: Curves.easeOutCubic,
                                      );
                                    },
                                    child: const Text('Next'),
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        step.title,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.textHint,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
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

enum _Illustration { hand, grid, preview }

class _TutorialStepData {
  const _TutorialStepData({
    required this.title,
    required this.body,
    required this.illustration,
  });

  final String title;
  final String body;
  final _Illustration illustration;
}

class _TutorialPage extends StatelessWidget {
  const _TutorialPage({required this.data});

  final _TutorialStepData data;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.lg,
      ),
      child: Column(
        children: <Widget>[
          SizedBox(
            height: 280,
            child: switch (data.illustration) {
              _Illustration.hand => const _HandIllustration(),
              _Illustration.grid => const _WidgetGridIllustration(),
              _Illustration.preview => _PreviewIllustration(),
            },
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            data.body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.textSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final WidgetStyle style = WidgetStyleCatalog.defaultStyle(
      WidgetFamily.note,
    );
    return Center(
      child: SizedBox(
        width: 310,
        child: WidgetPreview(
          family: WidgetFamily.note,
          style: style,
          config: const WidgetConfig(styleId: 'note_classic'),
          data: WidgetPreviewData.sample(WidgetFamily.note),
        ),
      ),
    );
  }
}

class _HandIllustration extends StatelessWidget {
  const _HandIllustration();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Center(
      child: CustomPaint(
        size: const Size(260, 260),
        painter: _PhoneOutlinePainter(
          color: colors.outline,
          accent: colors.primary,
          fill: colors.card,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _WidgetGridIllustration extends StatelessWidget {
  const _WidgetGridIllustration();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Center(
      child: Container(
        width: 270,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: AppRadius.xlAll,
          border: Border.all(color: colors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.widgets_rounded, color: colors.primary, size: 18),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'MyNotes widgets',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: _WidgetSwatch(
                    label: 'Note',
                    family: WidgetFamily.note,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _WidgetSwatch(
                    label: 'Category',
                    family: WidgetFamily.category,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: _WidgetSwatch(
                    label: 'Calendar',
                    family: WidgetFamily.calendarMonth,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _WidgetSwatch(
                    label: 'Shortcut',
                    family: WidgetFamily.shortcut,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WidgetSwatch extends StatelessWidget {
  const _WidgetSwatch({required this.label, required this.family});

  final String label;
  final WidgetFamily family;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      height: 74,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(family.icon, color: colors.primary, size: 18),
          const Spacer(),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textSecondary,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneOutlinePainter extends CustomPainter {
  const _PhoneOutlinePainter({
    required this.color,
    required this.accent,
    required this.fill,
  });

  final Color color;
  final Color accent;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect phone = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width * 0.46,
        height: size.height * 0.84,
      ),
      const Radius.circular(22),
    );
    canvas.drawRRect(phone, Paint()..color = fill);
    canvas.drawRRect(
      phone,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final Paint accentPaint = Paint()..color = accent;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.18),
      size.width * 0.035,
      accentPaint,
    );
    for (int i = 0; i < 3; i++) {
      final Rect card = Rect.fromLTWH(
        size.width * 0.34,
        size.height * (0.28 + i * 0.14),
        size.width * 0.32,
        size.height * 0.09,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(card, const Radius.circular(8)),
        Paint()..color = accent.withValues(alpha: 0.12),
      );
      canvas.drawLine(
        Offset(card.left + 10, card.center.dy),
        Offset(card.right - 10, card.center.dy),
        Paint()
          ..color = accent.withValues(alpha: 0.45)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    final Paint fingertip = Paint()..color = accent;
    canvas.drawCircle(
      Offset(size.width * 0.66, size.height * 0.67),
      size.width * 0.055,
      fingertip,
    );
    canvas.drawCircle(
      Offset(size.width * 0.66, size.height * 0.67),
      size.width * 0.085,
      Paint()
        ..color = accent.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PhoneOutlinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.accent != accent ||
        oldDelegate.fill != fill;
  }
}
