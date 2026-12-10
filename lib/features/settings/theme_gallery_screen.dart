import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/count_badge.dart';
import '../../core/widgets/note_card.dart';
import '../../core/widgets/palette_grid.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/search_field.dart';
import 'theme_mode_controller.dart';

/// Hidden QA theme gallery. Open it by long-pressing the version row in
/// Settings or the copyright line in About.
class ThemeGalleryScreen extends ConsumerStatefulWidget {
  const ThemeGalleryScreen({super.key});

  @override
  ConsumerState<ThemeGalleryScreen> createState() => _ThemeGalleryScreenState();
}

class _ThemeGalleryScreenState extends ConsumerState<ThemeGalleryScreen> {
  final TextEditingController _searchController = TextEditingController();
  Color _selected = AppColors.brandPrimary;
  final List<Color> _recent = <Color>[AppColors.brandPrimary];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectColor(Color color) {
    setState(() {
      _selected = color;
      _recent.removeWhere(
        (Color value) => value.toARGB32() == color.toARGB32(),
      );
      _recent.insert(0, color);
      if (_recent.length > 8) {
        _recent.removeLast();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final TextDirection? override = ref.watch(textDirectionOverrideProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.galleryTitle),
        actions: <Widget>[
          IconButton(
            tooltip: context.isDark
                ? l10n.settingsThemeLight
                : l10n.settingsThemeDark,
            onPressed: () {
              ref
                  .read(themeModeControllerProvider.notifier)
                  .setMode(context.isDark ? ThemeMode.light : ThemeMode.dark);
            },
            icon: Icon(
              context.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              Text(
                l10n.gallerySubtitle,
                style: text.bodyMedium?.copyWith(color: colors.textTertiary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.galleryHint,
                style: text.bodySmall?.copyWith(color: colors.textHint),
              ),
              _GallerySection(
                title: l10n.galleryBrand,
                child: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: <Widget>[
                    for (final ({String name, Color color}) sample
                        in AppColors.brandSamples)
                      _ColorTokenTile(name: sample.name, color: sample.color),
                  ],
                ),
              ),
              _GallerySection(
                title: l10n.gallerySurfaces,
                child: Card(
                  child: Column(
                    children: <Widget>[
                      for (final (String, Color) entry in <(String, Color)>[
                        ('primary', colors.primary),
                        ('primary container', colors.primaryContainer),
                        ('background', colors.background),
                        ('surface lowest', colors.surfaceLowest),
                        ('surface low', colors.surfaceLow),
                        ('surface container', colors.surfaceContainer),
                        ('surface high', colors.surfaceHigh),
                        ('on surface', colors.onSurface),
                        ('text secondary', colors.textSecondary),
                        ('text tertiary', colors.textTertiary),
                        ('outline', colors.outline),
                        ('outline variant', colors.outlineVariant),
                        ('error', colors.error),
                        ('success', colors.success),
                        ('warning', colors.warning),
                        ('highlight', colors.highlight),
                      ])
                        _TokenRow(name: entry.$1, color: entry.$2),
                    ],
                  ),
                ),
              ),
              _GallerySection(
                title: l10n.galleryText,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Display large · 40 / 800',
                          style: text.displayLarge?.copyWith(
                            color: colors.textHint,
                            fontSize: 10,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text('A quiet place', style: text.displayLarge),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Headline medium · 24 / 800',
                          style: text.labelSmall?.copyWith(
                            color: colors.textHint,
                          ),
                        ),
                        Text('Organize it later', style: text.headlineMedium),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Title small · 18 / 600',
                          style: text.labelSmall?.copyWith(
                            color: colors.textHint,
                          ),
                        ),
                        Text('Weekend reset', style: text.titleSmall),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Body large · 16 / 500',
                          style: text.labelSmall?.copyWith(
                            color: colors.textHint,
                          ),
                        ),
                        Text(
                          'Capture a thought before it slips away.',
                          style: text.bodyLarge,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Body small · 12 / 500',
                          style: text.labelSmall?.copyWith(
                            color: colors.textHint,
                          ),
                        ),
                        Text(
                          'Everything stays on your device.',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _GallerySection(
                title: l10n.gallerySwatches,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: PaletteGrid(
                          selectedColor: _selected,
                          onSelected: _selectColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _selected,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.textHint),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            AppPalette.hex(_selected),
                            style: text.titleSmall,
                          ),
                        ),
                        Text(
                          'Recent',
                          style: text.labelSmall?.copyWith(
                            color: colors.textHint,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        for (final Color color in _recent)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: GestureDetector(
                              onTap: () => _selectColor(color),
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: colors.textHint.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Selected swatch preview',
                              style: text.labelSmall?.copyWith(
                                color: colors.textHint,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'The quick brown fox remembers everything.',
                              style: text.bodyLarge?.copyWith(color: _selected),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _selected,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Icon(Icons.edit_note_rounded, color: _selected),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  'Check / icon tint',
                                  style: text.bodySmall?.copyWith(
                                    color: _selected,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _GallerySection(
                title: l10n.galleryComponents,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        FilledButton(
                          onPressed: () {},
                          child: const Text('Primary'),
                        ),
                        OutlinedButton(
                          onPressed: () {},
                          child: const Text('Secondary'),
                        ),
                        TextButton(onPressed: () {}, child: const Text('Text')),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.danger,
                          ),
                          onPressed: () {},
                          child: const Text('Destructive'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        PillButton(
                          label: 'Selected',
                          icon: Icons.check_rounded,
                          selected: true,
                          onPressed: () {},
                        ),
                        PillButton(
                          label: 'Filter',
                          icon: Icons.tune_rounded,
                          onPressed: () {},
                        ),
                        const CountBadge(count: 12),
                        const CountBadge(count: 3, color: Color(0xFF36D057)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SearchField(
                      controller: _searchController,
                      hintText: 'Search notes',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: 340,
                      child: NoteCard(
                        note: NoteSummary(
                          id: 1,
                          uuid: 'gallery',
                          title: 'Weekend reset',
                          plainText:
                              'Water the plants, plan meals, call family, and tidy the desk.',
                          noteType: 'checklist',
                          categoryId: 1,
                          categoryName: 'Personal',
                          categoryColorHex: '#149EFE',
                          pinned: true,
                          favorite: true,
                          archived: false,
                          locked: false,
                          hasChecklist: true,
                          wordCount: 12,
                          updatedAt: DateTime.now(),
                        ),
                        onTap: () {},
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        OutlinedButton(
                          onPressed: () => showAppDialog<void>(
                            context: context,
                            title: 'Dialog shell',
                            icon: Icons.chat_bubble_outline_rounded,
                            actions: <Widget>[
                              FilledButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Close'),
                              ),
                            ],
                            child: const Text(
                              'This dialog demonstrates the shared 16 dp shell, '
                              'scrollable body, and 560 dp maximum width.',
                            ),
                          ),
                          child: const Text('Show dialog'),
                        ),
                        OutlinedButton(
                          onPressed: () => showConfirmSheet(
                            context: context,
                            title: 'Delete note?',
                            message:
                                'This dialog demonstrates the shared confirmation sheet.',
                            confirmLabel: 'Delete',
                            destructive: true,
                            icon: Icons.delete_outline_rounded,
                          ),
                          child: const Text('Confirm sheet'),
                        ),
                        const SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            value: 0.4,
                            strokeWidth: 2.4,
                          ),
                        ),
                        CategoryDot(
                          color: colors.primary,
                          size: 14,
                          ring: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _GallerySection(
                title: l10n.galleryDirection,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Temporarily flips the whole app for layout QA. No strings are translated by this switch.',
                      style: text.bodySmall?.copyWith(
                        color: colors.textTertiary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<String>>[
                        ButtonSegment<String>(
                          value: 'auto',
                          label: Text(l10n.galleryDirectionAuto),
                        ),
                        ButtonSegment<String>(
                          value: 'ltr',
                          label: Text(l10n.galleryDirectionLtr),
                        ),
                        ButtonSegment<String>(
                          value: 'rtl',
                          label: Text(l10n.galleryDirectionRtl),
                        ),
                      ],
                      selected: <String>{
                        switch (override) {
                          null => 'auto',
                          TextDirection.ltr => 'ltr',
                          TextDirection.rtl => 'rtl',
                        },
                      },
                      onSelectionChanged: (Set<String> value) {
                        ref
                            .read(textDirectionOverrideProvider.notifier)
                            .state = switch (value.first) {
                          'ltr' => TextDirection.ltr,
                          'rtl' => TextDirection.rtl,
                          _ => null,
                        };
                      },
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

class _GallerySection extends StatelessWidget {
  const _GallerySection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _ColorTokenTile extends StatelessWidget {
  const _ColorTokenTile({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return SizedBox(
      width: 92,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 92,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.textHint.withValues(alpha: 0.3)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textSecondary,
              letterSpacing: 0,
            ),
          ),
          Text(
            AppPalette.shortHex(color),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textHint,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _TokenRow extends StatelessWidget {
  const _TokenRow({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: colors.textHint.withValues(alpha: 0.3)),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              name,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
            ),
          ),
          Text(
            AppPalette.shortHex(color),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textHint,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
