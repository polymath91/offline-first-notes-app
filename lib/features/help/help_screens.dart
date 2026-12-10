import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_info.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/section_header.dart';
import 'help_content.dart';
import 'support_actions.dart';

/// S-56 Help center with searchable topics and support entry points.
class HelpCenterScreen extends ConsumerStatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openTopic(HelpTopic topic) {
    if (topic.route != null) {
      context.push(topic.route!);
      return;
    }
    if (topic.faqId != null) {
      context.push('/settings/help/faq?focus=${topic.faqId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final String query = _query.trim().toLowerCase();
    final List<HelpTopic> topics = query.isEmpty
        ? HelpContent.topics
        : HelpContent.topics
              .where((HelpTopic topic) => topic.matches(query))
              .toList(growable: false);

    final Map<String, List<HelpTopic>> grouped = <String, List<HelpTopic>>{};
    for (final HelpTopic topic in topics) {
      grouped.putIfAbsent(topic.group, () => <HelpTopic>[]).add(topic);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: Icon(
                        Icons.support_agent_rounded,
                        color: colors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.helpSubtitle,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: colors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.helpContactBody,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colors.textSecondary,
                                  height: 1.45,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SearchField(
                controller: _controller,
                hintText: l10n.helpSearchHint,
                onChanged: (String value) => setState(() => _query = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (topics.isEmpty)
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: l10n.helpNoResultsTitle,
                  message: l10n.helpNoResultsBody,
                  compact: true,
                )
              else
                for (final MapEntry<String, List<HelpTopic>> entry
                    in grouped.entries) ...<Widget>[
                  SectionHeader(
                    title: entry.key,
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm,
                      right: AppSpacing.sm,
                      top: AppSpacing.md,
                      bottom: AppSpacing.sm,
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Column(
                        children: <Widget>[
                          for (
                            int i = 0;
                            i < entry.value.length;
                            i++
                          ) ...<Widget>[
                            IconTile(
                              icon: entry.value[i].icon,
                              title: entry.value[i].title,
                              subtitle: entry.value[i].summary,
                              onTap: () => _openTopic(entry.value[i]),
                            ),
                            if (i != entry.value.length - 1)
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
              const SizedBox(height: AppSpacing.xl),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.helpContactTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.helpContactBody,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          FilledButton.icon(
                            onPressed: () =>
                                context.push('/settings/help/report'),
                            icon: const Icon(
                              Icons.bug_report_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.helpContactAction),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/settings/help/faq'),
                            icon: const Icon(Icons.quiz_outlined, size: 18),
                            label: Text(l10n.helpFaqAction),
                          ),
                          TextButton.icon(
                            onPressed: () => _email(context, l10n),
                            icon: const Icon(
                              Icons.mail_outline_rounded,
                              size: 18,
                            ),
                            label: Text(l10n.helpEmail),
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
      ),
    );
  }

  Future<void> _email(BuildContext context, AppLocalizations l10n) async {
    final bool sent = await sendSupportEmail(
      subject: l10n.supportEmailSubject,
      body: 'Hello MyNotes team,\n\n',
    );
    if (!sent && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.supportEmailMissing)));
    }
  }
}

/// S-57 FAQ with expandable answers and local helpfulness feedback.
class FaqScreen extends ConsumerStatefulWidget {
  const FaqScreen({super.key, this.initialQuestionId});

  final String? initialQuestionId;

  @override
  ConsumerState<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends ConsumerState<FaqScreen> {
  final TextEditingController _controller = TextEditingController();
  final Set<String> _expanded = <String>{};
  String _query = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialQuestionId != null) {
      _expanded.add(widget.initialQuestionId!);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _feedback(BuildContext context, bool helpful) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!helpful) {
      await showAppDialog<void>(
        context: context,
        title: l10n.faqThanksTitle,
        icon: Icons.forum_outlined,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.push('/settings/help/report');
            },
            child: Text(l10n.faqOpenReport),
          ),
        ],
        child: Text(
          l10n.faqThanksBody,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
            height: 1.55,
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.faqThanksTitle)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final String query = _query.trim().toLowerCase();
    final List<FaqEntry> entries = query.isEmpty
        ? HelpContent.faqs
        : HelpContent.faqs
              .where((FaqEntry entry) => entry.matches(query))
              .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.faqTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.helpEmail,
            onPressed: () => _email(context, l10n),
            icon: const Icon(Icons.mail_outline_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              Text(
                l10n.faqSubtitle,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.md),
              SearchField(
                controller: _controller,
                hintText: l10n.commonSearch,
                onChanged: (String value) => setState(() => _query = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (entries.isEmpty)
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: l10n.helpNoResultsTitle,
                  message: l10n.helpNoResultsBody,
                  compact: true,
                )
              else
                for (final FaqEntry entry in entries) ...<Widget>[
                  Card(
                    child: Column(
                      children: <Widget>[
                        Semantics(
                          button: true,
                          expanded: _expanded.contains(entry.id),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                if (!_expanded.remove(entry.id)) {
                                  _expanded.add(entry.id);
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      entry.question,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(color: colors.textPrimary),
                                    ),
                                  ),
                                  AnimatedRotation(
                                    turns: _expanded.contains(entry.id)
                                        ? 0.5
                                        : 0,
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      Icons.expand_more_rounded,
                                      color: colors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          firstChild: const SizedBox(width: double.infinity),
                          secondChild: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              0,
                              AppSpacing.lg,
                              AppSpacing.lg,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  entry.answer,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: colors.textSecondary,
                                        height: 1.6,
                                      ),
                                ),
                                if (entry.route != null) ...<Widget>[
                                  const SizedBox(height: AppSpacing.sm),
                                  TextButton.icon(
                                    onPressed: () => context.push(entry.route!),
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 16,
                                    ),
                                    label: Text(l10n.helpOpenFeature),
                                  ),
                                ],
                                Divider(
                                  height: AppSpacing.xl,
                                  color: colors.outlineVariant,
                                ),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      l10n.faqHelpfulQuestion,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colors.textTertiary,
                                          ),
                                    ),
                                    OutlinedButton(
                                      onPressed: () => _feedback(context, true),
                                      child: Text(l10n.faqHelpfulYes),
                                    ),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _feedback(context, false),
                                      child: Text(l10n.faqHelpfulNo),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          crossFadeState: _expanded.contains(entry.id)
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          duration: const Duration(milliseconds: 180),
                          sizeCurve: Curves.easeOutCubic,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _email(BuildContext context, AppLocalizations l10n) async {
    final bool sent = await sendSupportEmail(
      subject: l10n.supportEmailSubject,
      body: 'Hello MyNotes team,\n\n',
    );
    if (!sent && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.supportEmailMissing)));
    }
  }
}

/// S-60 Follow us. All links are external; no embedded social SDKs.
class FollowUsScreen extends StatelessWidget {
  const FollowUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final List<_SocialLink> links = <_SocialLink>[
      _SocialLink(
        label: l10n.followWebsite,
        icon: Icons.public_rounded,
        color: colors.primary,
        url: AppInfo.website,
        internal: true,
      ),
      _SocialLink(
        label: l10n.followInstagram,
        icon: Icons.camera_alt_outlined,
        color: const Color(0xFFD44A7A),
        url: 'https://www.instagram.com',
      ),
      _SocialLink(
        label: l10n.followYouTube,
        icon: Icons.play_circle_outline_rounded,
        color: const Color(0xFFEC6C58),
        url: 'https://www.youtube.com',
      ),
      _SocialLink(
        label: l10n.followX,
        icon: Icons.alternate_email_rounded,
        color: colors.textPrimary,
        url: 'https://x.com',
      ),
      _SocialLink(
        label: l10n.followPinterest,
        icon: Icons.push_pin_outlined,
        color: const Color(0xFFEF8C56),
        url: 'https://www.pinterest.com',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.followTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: <Widget>[
              Text(
                l10n.followSubtitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.followIntro,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: <Widget>[
                      for (final _SocialLink link in links)
                        IconTile(
                          icon: link.icon,
                          title: link.label,
                          color: link.color,
                          onTap: () => _open(context, l10n, link),
                        ),
                      IconTile(
                        icon: Icons.mail_outline_rounded,
                        title: l10n.followEmail,
                        color: colors.gold,
                        onTap: () => _email(context, l10n),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    AppLocalizations l10n,
    _SocialLink link,
  ) async {
    if (link.internal) {
      context.push(
        '/settings/help/browser?url=${Uri.encodeComponent(link.url)}',
      );
      return;
    }
    final bool opened = await openExternalLink(link.url);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.followOpenFailed)));
    }
  }

  Future<void> _email(BuildContext context, AppLocalizations l10n) async {
    final bool sent = await sendSupportEmail(
      subject: l10n.supportEmailSubject,
      body: 'Hello MyNotes team,\n\n',
    );
    if (!sent && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.supportEmailMissing)));
    }
  }
}

/// S-61 Help us translate. Volunteer credits, no VIP rewards.
class TranslateScreen extends StatelessWidget {
  const TranslateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final List<Locale> locales = AppLocalizations.supportedLocales;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.translateTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.translate_rounded, color: colors.primary),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.translateSubtitle,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: colors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.translateIntro,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.translateLanguages,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < locales.length; i++) ...<Widget>[
                        ListTile(
                          leading: Icon(
                            Icons.language_rounded,
                            color: colors.primary,
                            size: 20,
                          ),
                          title: Text(_localeName(locales[i])),
                          subtitle: Text(
                            '${l10n.translateStatusCore} · '
                            '${l10n.translateStatusFallback}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.textTertiary),
                          ),
                          trailing: locales[i].languageCode == 'en'
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: colors.success,
                                  size: 18,
                                )
                              : Icon(
                                  Icons.translate_rounded,
                                  color: colors.textHint,
                                  size: 18,
                                ),
                        ),
                        if (i != locales.length - 1)
                          Divider(
                            height: 1,
                            indent: 56,
                            color: colors.outlineVariant,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.translateHelpTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.translateHelpBody,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        onPressed: () => _email(context, l10n),
                        icon: const Icon(Icons.mail_outline_rounded, size: 18),
                        label: Text(l10n.translateHelpAction),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.translateNoReward,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textHint,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Text(
                  l10n.translateContributors,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textHint,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _email(BuildContext context, AppLocalizations l10n) async {
    final bool sent = await sendSupportEmail(
      subject: '${l10n.translateTitle} · ${l10n.appTitle}',
      body:
          'Hello MyNotes team,\n\n'
          'I would like to help translate MyNotes.\n'
          'Languages I can help with:\n\n',
    );
    if (!sent && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.supportEmailMissing)));
    }
  }

  static String _localeName(Locale locale) {
    switch (locale.languageCode) {
      case 'ar':
        return 'العربية';
      case 'bn':
        return 'বাংলা';
      case 'cs':
        return 'Čeština';
      case 'de':
        return 'Deutsch';
      case 'el':
        return 'Ελληνικά';
      case 'es':
        return 'Español';
      case 'fa':
        return 'فارسی';
      case 'fr':
        return 'Français';
      case 'hi':
        return 'हिन्दी';
      case 'hu':
        return 'Magyar';
      case 'id':
        return 'Bahasa Indonesia';
      case 'it':
        return 'Italiano';
      case 'ja':
        return '日本語';
      case 'ko':
        return '한국어';
      case 'ms':
        return 'Bahasa Melayu';
      case 'nl':
        return 'Nederlands';
      case 'pl':
        return 'Polski';
      case 'pt':
        return 'Português';
      case 'ro':
        return 'Română';
      case 'ru':
        return 'Русский';
      case 'th':
        return 'ไทย';
      case 'tr':
        return 'Türkçe';
      case 'uk':
        return 'Українська';
      case 'vi':
        return 'Tiếng Việt';
      case 'zh':
        return locale.scriptCode == 'Hant' ? '繁體中文' : '简体中文';
      default:
        return 'English';
    }
  }
}

class _SocialLink {
  const _SocialLink({
    required this.label,
    required this.icon,
    required this.color,
    required this.url,
    this.internal = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final String url;
  final bool internal;
}
