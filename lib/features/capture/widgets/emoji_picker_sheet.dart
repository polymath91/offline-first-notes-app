import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../catalog/catalog_models.dart';
import '../catalog/emoji_catalog.dart';

Future<String?> showEmojiPickerSheet(BuildContext context) {
  return showAppSheet<String>(
    context: context,
    builder: (BuildContext sheetContext) => const _EmojiPickerSheet(),
  );
}

class _EmojiPickerSheet extends ConsumerStatefulWidget {
  const _EmojiPickerSheet();

  @override
  ConsumerState<_EmojiPickerSheet> createState() => _EmojiPickerSheetState();
}

class _EmojiPickerSheetState extends ConsumerState<_EmojiPickerSheet> {
  late final TextEditingController _search = TextEditingController();
  String _category = 'Smileys';
  String _query = '';
  List<String> _recent = const <String>[];

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final List<String> recent = await bootstrap.recentItems.list(
      'emoji',
      limit: 16,
    );
    if (mounted) {
      setState(() => _recent = recent);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _insert(String glyph) async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.recentItems.record('emoji', glyph);
    if (mounted) {
      Navigator.of(context).pop(glyph);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final List<EmojiItem> items = _query.trim().isEmpty
        ? EmojiCatalog.byCategory(_category)
        : EmojiCatalog.search(_query);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Emoji',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            TextField(
              controller: _search,
              onChanged: (String value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search emoji',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_query.trim().isEmpty) ...<Widget>[
              if (_recent.isNotEmpty) ...<Widget>[
                Text(
                  'Recent',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: colors.textTertiary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 4,
                  children: <Widget>[
                    for (final String glyph in _recent)
                      _EmojiButton(glyph: glyph, onTap: () => _insert(glyph)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final String category in EmojiCatalog.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: _category == category,
                          onSelected: (_) =>
                              setState(() => _category = category),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: GridView.builder(
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final EmojiItem item = items[index];
                  return Tooltip(
                    message: item.name,
                    child: _EmojiButton(
                      glyph: item.glyph,
                      onTap: () => _insert(item.glyph),
                    ),
                  );
                },
              ),
            ),
            Text(
              'Unicode emoji with categories, search, and recent picks. No gated packs.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmojiButton extends StatelessWidget {
  const _EmojiButton({required this.glyph, required this.onTap});

  final String glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(glyph, style: const TextStyle(fontSize: 24)),
        ),
      ),
    );
  }
}
