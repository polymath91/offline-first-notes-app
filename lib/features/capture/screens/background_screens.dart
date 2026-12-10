import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../catalog/catalog_models.dart';
import '../catalog/note_background_catalog.dart';
import '../data/background_repository.dart';
import '../data/capture_providers.dart';
import '../widgets/background_widgets.dart';
import '../widgets/color_picker_sheet.dart';

@immutable
class BackgroundChoice {
  const BackgroundChoice.builtIn(this.builtIn) : custom = null, clear = false;
  const BackgroundChoice.custom(this.custom) : builtIn = null, clear = false;
  const BackgroundChoice.clear() : builtIn = null, custom = null, clear = true;

  final NoteBackground? builtIn;
  final CustomBackground? custom;
  final bool clear;
}

/// S-24/S-25: browse all note backgrounds or manage personal photo papers.
class BackgroundGalleryScreen extends ConsumerStatefulWidget {
  const BackgroundGalleryScreen({
    super.key,
    this.selectedId,
    this.selectedCustomId,
    this.initialFilter,
  });

  final int? selectedId;
  final int? selectedCustomId;
  final String? initialFilter;

  @override
  ConsumerState<BackgroundGalleryScreen> createState() =>
      _BackgroundGalleryScreenState();
}

class _BackgroundGalleryScreenState
    extends ConsumerState<BackgroundGalleryScreen> {
  final TextEditingController _search = TextEditingController();
  String _filter = 'All';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter ?? 'All';
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AsyncValue<List<CustomBackground>> customAsync = ref.watch(
      customBackgroundsProvider,
    );
    final BackgroundRepository? backgroundRepository = ref
        .watch(backgroundRepositoryProvider)
        .valueOrNull;
    final List<NoteBackground> catalog = _filter == 'All' || _filter == 'Mine'
        ? const <NoteBackground>[]
        : NoteBackgroundCatalog.search(_query)
              .where((NoteBackground item) => item.pack == _filter)
              .toList(growable: false);
    final List<NoteBackground> searched = _filter == 'All'
        ? NoteBackgroundCatalog.search(_query)
        : catalog;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Note backgrounds'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Add a photo background',
            onPressed: _addPhoto,
            icon: const Icon(Icons.add_photo_alternate_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: TextField(
                  controller: _search,
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Search backgrounds',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: <Widget>[
                    for (final String filter in <String>[
                      'All',
                      ...NoteBackgroundCatalog.packs,
                      'Mine',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: <Widget>[
                    Text(
                      _filter == 'Mine'
                          ? 'Photo backgrounds'
                          : '${searched.length} backgrounds · all free',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => Navigator.of(
                        context,
                      ).pop(const BackgroundChoice.clear()),
                      icon: const Icon(
                        Icons.format_color_reset_rounded,
                        size: 17,
                      ),
                      label: const Text('No background'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _filter == 'Mine'
                    ? customAsync.when(
                        loading: () => const LoadingState(),
                        error: (Object error, StackTrace stack) =>
                            const EmptyState(
                              icon: Icons.broken_image_outlined,
                              title: 'Photo backgrounds unavailable',
                              message: 'Try reopening this screen.',
                            ),
                        data: (List<CustomBackground> items) {
                          if (items.isEmpty) {
                            return EmptyState(
                              icon: Icons.add_photo_alternate_outlined,
                              title: 'No photo backgrounds yet',
                              message:
                                  'Turn a favorite photo into a private paper for your notes.',
                              action: FilledButton.icon(
                                onPressed: _addPhoto,
                                icon: const Icon(
                                  Icons.add_photo_alternate_outlined,
                                ),
                                label: const Text('Add a photo'),
                              ),
                            );
                          }
                          return GridView.builder(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: items.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 210,
                                  childAspectRatio: 0.72,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                ),
                            itemBuilder: (BuildContext context, int index) {
                              final CustomBackground item = items[index];
                              return _CustomBackgroundTile(
                                background: item,
                                path:
                                    backgroundRepository?.resolve(item) ??
                                    item.localPath,
                                selected: widget.selectedCustomId == item.id,
                                onTap: () => Navigator.of(
                                  context,
                                ).pop(BackgroundChoice.custom(item)),
                                onLongPress: () => _customMenu(item),
                              );
                            },
                          );
                        },
                      )
                    : searched.isEmpty
                    ? const EmptyState(
                        icon: Icons.palette_outlined,
                        title: 'No backgrounds match',
                        message: 'Try a different pack or search word.',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: searched.length,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 180,
                              childAspectRatio: 0.72,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                        itemBuilder: (BuildContext context, int index) {
                          final NoteBackground item = searched[index];
                          return NoteBackgroundPreview(
                            background: item,
                            selected: widget.selectedId == item.id,
                            onTap: () => Navigator.of(
                              context,
                            ).pop(BackgroundChoice.builtIn(item)),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addPhoto() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 3000,
      imageQuality: 92,
    );
    if (file == null || !mounted) {
      return;
    }
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CustomBackgroundEditorScreen(imagePath: file.path),
      ),
    );
    if (saved == true) {
      ref.invalidate(customBackgroundsProvider);
      setState(() => _filter = 'Mine');
    }
  }

  Future<void> _customMenu(CustomBackground background) async {
    final String? action = await showAppSheet<String>(
      context: context,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: Icon(
                  background.pinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                ),
                title: Text(background.pinned ? 'Unpin' : 'Pin to Mine'),
                onTap: () => Navigator.of(sheetContext).pop('pin'),
              ),
              ListTile(
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text(
                  background.darkVariant
                      ? 'Use light variant'
                      : 'Use dark variant',
                ),
                onTap: () => Navigator.of(sheetContext).pop('dark'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Delete background'),
                onTap: () => Navigator.of(sheetContext).pop('delete'),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !mounted) {
      return;
    }
    final BackgroundRepository repository = await ref.read(
      backgroundRepositoryProvider.future,
    );
    switch (action) {
      case 'pin':
        await repository.update(background.id, pinned: !background.pinned);
      case 'dark':
        await repository.update(
          background.id,
          darkVariant: !background.darkVariant,
        );
      case 'delete':
        await repository.delete(background.id);
    }
    ref.invalidate(customBackgroundsProvider);
  }
}

class _CustomBackgroundTile extends StatelessWidget {
  const _CustomBackgroundTile({
    required this.background,
    required this.path,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final CustomBackground background;
  final String path;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(child: Icon(Icons.image_outlined)),
                ),
              ),
              if (background.darkVariant)
                const ColoredBox(color: Color(0x44000000)),
              if (background.pinned)
                const Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(
                    Icons.push_pin_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// S-25: pick a photo, tint it, and save it to the personal pack.
class CustomBackgroundEditorScreen extends ConsumerStatefulWidget {
  const CustomBackgroundEditorScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  ConsumerState<CustomBackgroundEditorScreen> createState() =>
      _CustomBackgroundEditorScreenState();
}

class _CustomBackgroundEditorScreenState
    extends ConsumerState<CustomBackgroundEditorScreen> {
  Color _tint = const Color(0x14FFFFFF);
  bool _dark = false;
  bool _pinned = true;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    final BackgroundRepository repository = await ref.read(
      backgroundRepositoryProvider.future,
    );
    await repository.saveImage(
      sourcePath: widget.imagePath,
      tint: _tint,
      darkVariant: _dark,
      pinned: _pinned,
    );
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom background'),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: <Widget>[
              AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(
                  borderRadius: AppRadius.mdAll,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.file(
                        File(widget.imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: colors.surfaceLow,
                          child: const Center(
                            child: Text('This photo could not be opened.'),
                          ),
                        ),
                      ),
                      ColoredBox(color: _tint),
                      if (_dark) const ColoredBox(color: Color(0x55000000)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Tint', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _TintSwatch(
                    color: const Color(0x00000000),
                    selected: _tint.toARGB32() == 0x00000000,
                    onTap: () =>
                        setState(() => _tint = const Color(0x00000000)),
                  ),
                  for (final Color color in AppPalette.flat.take(36))
                    _TintSwatch(
                      color: color.withValues(alpha: 0.28),
                      selected:
                          _tint.toARGB32() ==
                          color.withValues(alpha: 0.28).toARGB32(),
                      onTap: () =>
                          setState(() => _tint = color.withValues(alpha: 0.28)),
                    ),
                  InkWell(
                    onTap: () async {
                      final ColorPickerResult? result =
                          await showColorPickerSheet(
                            context,
                            title: 'Custom tint',
                            selected: _tint,
                          );
                      if (result != null && !result.reset && mounted) {
                        setState(
                          () => _tint = result.color.withValues(alpha: 0.28),
                        );
                      }
                    },
                    borderRadius: AppRadius.smAll,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.smAll,
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark variant'),
                subtitle: const Text(
                  'Deepen the photo for night-time reading.',
                ),
                value: _dark,
                onChanged: (bool value) => setState(() => _dark = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin to Mine'),
                subtitle: const Text(
                  'Keep this paper at the front of your pack.',
                ),
                value: _pinned,
                onChanged: (bool value) => setState(() => _pinned = value),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_saving ? 'Saving…' : 'Save background'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TintSwatch extends StatelessWidget {
  const _TintSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color,
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: selected
                ? context.colors.primary
                : context.colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: color.toARGB32() == 0x00000000
            ? Icon(
                Icons.block_rounded,
                size: 16,
                color: context.colors.textHint,
              )
            : null,
      ),
    );
  }
}
