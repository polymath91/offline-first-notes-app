import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/storage/error_log.dart';

/// Persisted theme mode (system / light / dark).
class ThemeModeController extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final bootstrap = await ref.watch(appBootstrapProvider.future);
    return bootstrap.settings.themeMode();
  }

  Future<void> setMode(ThemeMode mode) async {
    final AsyncValue<ThemeMode> previous = state;
    state = AsyncData<ThemeMode>(mode);
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.settings.setThemeMode(mode);
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'theme_mode');
      state = previous;
    }
  }
}

final AsyncNotifierProvider<ThemeModeController, ThemeMode>
themeModeControllerProvider =
    AsyncNotifierProvider<ThemeModeController, ThemeMode>(
      ThemeModeController.new,
    );

/// QA-only direction override used by the hidden theme gallery to verify RTL
/// layouts without changing the device locale.
final StateProvider<TextDirection?> textDirectionOverrideProvider =
    StateProvider<TextDirection?>((Ref ref) => null);

/// Keeps the override above the navigator so every route can be previewed.
final Provider<TextDirection?> effectiveDirectionProvider =
    Provider<TextDirection?>((Ref ref) {
      return ref.watch(textDirectionOverrideProvider);
    });
