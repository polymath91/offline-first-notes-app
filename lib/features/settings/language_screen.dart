import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/localization/locale_labels.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/search_field.dart';

/// Language picker with 27 locales, RTL indicators, and a system default.
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _select(String? code, AppLocalizations l10n) async {
    await ref.read(localeControllerProvider.notifier).setLocale(code);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.languageChanged)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final String? current = ref.watch(localeControllerProvider).valueOrNull;
    final String query = _query.trim().toLowerCase();
    final List<LocaleLabel> labels = supportedLocaleLabels
        .where(
          (LocaleLabel label) =>
              query.isEmpty ||
              label.native.toLowerCase().contains(query) ||
              label.english.toLowerCase().contains(query) ||
              label.code.toLowerCase().contains(query),
        )
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.languageTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.languageSubtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SearchField(
                      controller: _controller,
                      hintText: l10n.languageSearchHint,
                      onChanged: (String value) =>
                          setState(() => _query = value),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.languageCoreNote,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textHint,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  children: <Widget>[
                    if (query.isEmpty)
                      Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.auto_awesome_rounded,
                            color: colors.primary,
                          ),
                          title: Text(l10n.languageSystem),
                          subtitle: Text(l10n.languageSystemSubtitle),
                          trailing: current == null
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: colors.primary,
                                )
                              : null,
                          onTap: () => _select(null, l10n),
                        ),
                      ),
                    if (query.isEmpty) const SizedBox(height: AppSpacing.md),
                    if (labels.isEmpty)
                      EmptyState(
                        icon: Icons.search_off_rounded,
                        title: l10n.helpNoResultsTitle,
                        message: l10n.helpNoResultsBody,
                        compact: true,
                      )
                    else
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Column(
                            children: <Widget>[
                              for (
                                int i = 0;
                                i < labels.length;
                                i++
                              ) ...<Widget>[
                                ListTile(
                                  leading: CircleAvatar(
                                    radius: 18,
                                    backgroundColor: colors.accentTint,
                                    child: Text(
                                      labels[i].code
                                          .split('_')
                                          .first
                                          .toUpperCase(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: colors.primary,
                                            letterSpacing: 0,
                                          ),
                                    ),
                                  ),
                                  title: Text(labels[i].native),
                                  subtitle: Text(
                                    labels[i].rtl
                                        ? '${labels[i].english} · ${l10n.languageRtlHint}'
                                        : labels[i].english,
                                  ),
                                  trailing: current == labels[i].code
                                      ? Icon(
                                          Icons.check_circle_rounded,
                                          color: colors.primary,
                                        )
                                      : null,
                                  onTap: () => _select(labels[i].code, l10n),
                                ),
                                if (i != labels.length - 1)
                                  Divider(
                                    height: 1,
                                    indent: 64,
                                    color: colors.outlineVariant,
                                  ),
                              ],
                            ],
                          ),
                        ),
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
