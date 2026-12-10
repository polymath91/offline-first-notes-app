import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../catalog/catalog_models.dart';
import '../catalog/drawing_catalog.dart';
import 'drawing_painter.dart';

Future<DrawingBackground?> showDrawingBackgroundPicker(
  BuildContext context, {
  int? selectedId,
}) {
  return showAppSheet<DrawingBackground>(
    context: context,
    builder: (BuildContext sheetContext) =>
        _DrawingBackgroundSheet(selectedId: selectedId),
  );
}

class _DrawingBackgroundSheet extends StatefulWidget {
  const _DrawingBackgroundSheet({this.selectedId});

  final int? selectedId;

  @override
  State<_DrawingBackgroundSheet> createState() =>
      _DrawingBackgroundSheetState();
}

class _DrawingBackgroundSheetState extends State<_DrawingBackgroundSheet> {
  String _pack = 'Hot';

  @override
  Widget build(BuildContext context) {
    final List<DrawingBackground> items = DrawingCatalog.backgroundsFor(_pack);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.68,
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
                    'Drawing paper',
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
            Text(
              '${DrawingCatalog.backgroundSlots.length} free backgrounds across ${DrawingCatalog.backgroundPacks.length} packs.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.colors.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final String pack in DrawingCatalog.backgroundPacks)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(pack),
                        selected: _pack == pack,
                        onSelected: (_) => setState(() => _pack = pack),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: GridView.builder(
                itemCount: items.length + 1,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (BuildContext context, int index) {
                  if (index == 0) {
                    return _PaperTile(
                      background: DrawingCatalog.blank,
                      selected: widget.selectedId == null,
                      onTap: () =>
                          Navigator.of(context).pop(DrawingCatalog.blank),
                    );
                  }
                  final DrawingBackground item = items[index - 1];
                  return _PaperTile(
                    background: item,
                    selected: widget.selectedId == item.id,
                    onTap: () => Navigator.of(context).pop(item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperTile extends StatelessWidget {
  const _PaperTile({
    required this.background,
    required this.selected,
    required this.onTap,
  });

  final DrawingBackground background;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Container(
        decoration: BoxDecoration(
          color: background.paper,
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color: selected
                ? context.colors.primary
                : context.colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
                child: CustomPaint(
                  painter: _PaperPreviewPainter(background),
                  size: Size.infinite,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                background.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(letterSpacing: 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperPreviewPainter extends CustomPainter {
  const _PaperPreviewPainter(this.background);

  final DrawingBackground background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background.paper);
    paintDrawingBackground(canvas, size, background);
  }

  @override
  bool shouldRepaint(covariant _PaperPreviewPainter oldDelegate) => false;
}

Future<PatternStamp?> showPatternPicker(BuildContext context) {
  return showAppSheet<PatternStamp>(
    context: context,
    builder: (BuildContext sheetContext) => const _PatternSheet(),
  );
}

class _PatternSheet extends StatefulWidget {
  const _PatternSheet();

  @override
  State<_PatternSheet> createState() => _PatternSheetState();
}

class _PatternSheetState extends State<_PatternSheet> {
  String _pack = 'Basic';

  @override
  Widget build(BuildContext context) {
    final List<PatternStamp> items = DrawingCatalog.patternsFor(_pack);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.62,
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
                    'Pattern stamps',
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final String pack in DrawingCatalog.patternPacks)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(pack),
                        selected: _pack == pack,
                        onSelected: (_) => setState(() => _pack = pack),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: GridView.builder(
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final PatternStamp item = items[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(item),
                    borderRadius: AppRadius.mdAll,
                    child: Container(
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: item.alpha),
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(item.icon, color: item.color),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<StickerItem?> showStickerPicker(BuildContext context) {
  return showAppSheet<StickerItem>(
    context: context,
    builder: (BuildContext sheetContext) => const _StickerSheet(),
  );
}

class _StickerSheet extends StatefulWidget {
  const _StickerSheet();

  @override
  State<_StickerSheet> createState() => _StickerSheetState();
}

class _StickerSheetState extends State<_StickerSheet> {
  String _pack = 'Free';

  @override
  Widget build(BuildContext context) {
    final List<StickerItem> items = DrawingCatalog.stickersFor(_pack);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.62,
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
                    'Stickers',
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final String pack in DrawingCatalog.stickerPacks)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(pack),
                        selected: _pack == pack,
                        onSelected: (_) => setState(() => _pack = pack),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: GridView.builder(
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final StickerItem item = items[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(item),
                    borderRadius: AppRadius.mdAll,
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.colors.surfaceLow,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(
                          color: context.colors.outlineVariant,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          item.glyph,
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<WashiTape?> showTapePicker(BuildContext context) {
  return showAppSheet<WashiTape>(
    context: context,
    builder: (BuildContext sheetContext) => const _TapeSheet(),
  );
}

class _TapeSheet extends StatefulWidget {
  const _TapeSheet();

  @override
  State<_TapeSheet> createState() => _TapeSheetState();
}

class _TapeSheetState extends State<_TapeSheet> {
  String _pack = 'Free';

  @override
  Widget build(BuildContext context) {
    final List<WashiTape> items = DrawingCatalog.tapesFor(_pack);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.58,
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
                    'Washi tape',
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final String pack in DrawingCatalog.tapePacks)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(pack),
                        selected: _pack == pack,
                        onSelected: (_) => setState(() => _pack = pack),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: GridView.builder(
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 3,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final WashiTape item = items[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(item),
                    borderRadius: AppRadius.mdAll,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: item.colors),
                        borderRadius: AppRadius.smAll,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.pattern.name,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
