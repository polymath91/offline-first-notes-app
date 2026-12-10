import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../core/localization/generated/app_localizations.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/theme_mode_controller.dart';
import 'router.dart';

/// Root application widget. Watches the persisted theme mode and the QA
/// direction override used by the hidden gallery.
class EasyNotesApp extends ConsumerWidget {
  const EasyNotesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ThemeMode> themeAsync = ref.watch(
      themeModeControllerProvider,
    );
    final ThemeMode mode = themeAsync.valueOrNull ?? ThemeMode.system;
    final TextDirection? directionOverride = ref.watch(
      textDirectionOverrideProvider,
    );
    final String? localeCode = ref.watch(localeControllerProvider).valueOrNull;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      locale: localeFromCode(localeCode),
      routerConfig: appRouter,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (BuildContext context, Widget? child) {
        // Keep intl's default locale in step with the app locale so every
        // DateFormat and NumberFormat on the screen is localized too.
        intl.Intl.defaultLocale = Localizations.localeOf(
          context,
        ).toLanguageTag();
        final Widget content = child ?? const SizedBox.shrink();
        if (directionOverride == null) {
          return content;
        }
        return Directionality(textDirection: directionOverride, child: content);
      },
    );
  }
}
