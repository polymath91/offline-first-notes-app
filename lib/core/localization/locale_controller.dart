import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../storage/error_log.dart';

/// Persisted app locale. A `null` value means "follow the device".
class LocaleController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final bootstrap = await ref.watch(appBootstrapProvider.future);
    return _normalize(await bootstrap.settings.localeCode());
  }

  Future<void> setLocale(String? code) async {
    final AsyncValue<String?> previous = state;
    final String? normalized = _normalize(code);
    state = AsyncData<String?>(normalized);
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.settings.setLocaleCode(normalized ?? 'system');
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'locale');
      state = previous;
    }
  }

  static String? _normalize(String? code) {
    if (code == null || code.isEmpty || code == 'system') {
      return null;
    }
    return code;
  }
}

final AsyncNotifierProvider<LocaleController, String?>
localeControllerProvider = AsyncNotifierProvider<LocaleController, String?>(
  LocaleController.new,
);

/// Converts the persisted `zh_Hant`-style code into a [Locale].
Locale? localeFromCode(String? code) {
  if (code == null || code.isEmpty) {
    return null;
  }
  final List<String> parts = code.replaceAll('-', '_').split('_');
  if (parts.length >= 2) {
    return Locale.fromSubtags(
      languageCode: parts[0],
      scriptCode: parts[1].length == 4 ? parts[1] : null,
      countryCode: parts[1].length == 2 ? parts[1] : null,
    );
  }
  return Locale(parts[0]);
}
