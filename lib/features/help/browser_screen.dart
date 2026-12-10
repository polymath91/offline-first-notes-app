import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/error_state.dart';
import 'support_actions.dart';

/// S-63 In-app browser with a URL bar, progress, history controls, and an
/// explicit external-open escape hatch.
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key, this.initialUrl = ''});

  final String initialUrl;

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  late final TextEditingController _address;
  WebViewController? _controller;
  int _progress = 0;
  bool _loading = false;
  bool _canGoBack = false;
  bool _canGoForward = false;
  String? _error;
  String _currentUrl = '';

  /// webview_flutter provides a native view on Android, iOS, and macOS. The
  /// desktop QA build falls back to the user's system browser instead.
  bool get _webViewSupported {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.initialUrl;
    _address = TextEditingController(text: widget.initialUrl);
    if (!_webViewSupported) {
      return;
    }
    final WebViewController controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() {
                _progress = progress;
                _loading = progress < 100;
              });
            }
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _loading = true;
                _error = null;
                _currentUrl = url;
                _address.text = url;
              });
            }
            _updateHistory();
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _loading = false;
                _currentUrl = url;
                _address.text = url;
              });
            }
            _updateHistory();
          },
          onWebResourceError: (WebResourceError error) {
            if (error.isForMainFrame == false) {
              return;
            }
            if (mounted) {
              setState(() {
                _loading = false;
                _error = error.description;
              });
            }
          },
        ),
      );
    _controller = controller;
    if (_currentUrl.isNotEmpty) {
      _load(_currentUrl);
    }
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _updateHistory() async {
    final WebViewController? controller = _controller;
    if (controller == null) {
      return;
    }
    final bool back = await controller.canGoBack();
    final bool forward = await controller.canGoForward();
    if (mounted) {
      setState(() {
        _canGoBack = back;
        _canGoForward = forward;
      });
    }
  }

  Future<void> _load(String raw) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    String value = raw.trim();
    if (value.isEmpty) {
      return;
    }
    if (!value.contains('://')) {
      value = 'https://$value';
    }
    final Uri? uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.browserInvalidUrl)));
      return;
    }
    final WebViewController? controller = _controller;
    if (controller == null) {
      await openExternalLink(value);
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
      _currentUrl = value;
    });
    await controller.loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final WebViewController? controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.browserTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.browserBack,
            onPressed: _canGoBack && controller != null
                ? () async {
                    await controller.goBack();
                    await _updateHistory();
                  }
                : null,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          IconButton(
            tooltip: l10n.browserForward,
            onPressed: _canGoForward && controller != null
                ? () async {
                    await controller.goForward();
                    await _updateHistory();
                  }
                : null,
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
          IconButton(
            tooltip: l10n.browserReload,
            onPressed: _currentUrl.isEmpty || controller == null
                ? null
                : () => controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: l10n.browserExternal,
            onPressed: _currentUrl.isEmpty
                ? null
                : () async {
                    final bool opened = await openExternalLink(_currentUrl);
                    if (!opened && context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(content: Text(l10n.followOpenFailed)),
                        );
                    }
                  },
            icon: const Icon(Icons.open_in_new_rounded),
          ),
          IconButton(
            tooltip: l10n.browserSafetyTitle,
            onPressed: () => _showSafety(context, l10n),
            icon: const Icon(Icons.shield_outlined),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (_loading)
            LinearProgressIndicator(
              value: _progress <= 0 || _progress >= 100
                  ? null
                  : _progress / 100,
              minHeight: 2,
              color: colors.primary,
              backgroundColor: colors.surfaceContainer,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _address,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: l10n.browserAddressHint,
                      prefixIcon: Icon(
                        Icons.language_rounded,
                        size: 20,
                        color: colors.textTertiary,
                      ),
                      isDense: true,
                    ),
                    onSubmitted: _load,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: () => _load(_address.text),
                  child: Text(l10n.browserOpen),
                ),
              ],
            ),
          ),
          Expanded(
            child: !_webViewSupported
                ? _BrowserUnsupported(
                    url: _currentUrl.isEmpty
                        ? 'https://example.com/'
                        : _currentUrl,
                  )
                : _error != null
                ? ErrorState(
                    message: '${l10n.browserLoadFailed}\n${_error!}',
                    onRetry: _currentUrl.isEmpty
                        ? null
                        : () => _load(_currentUrl),
                  )
                : _currentUrl.isEmpty
                ? _BrowserStart(
                    onOpen: (String value) {
                      _address.text = value;
                      _load(value);
                    },
                    url: 'https://example.com/',
                  )
                : controller == null
                ? const SizedBox.shrink()
                : WebViewWidget(controller: controller),
          ),
        ],
      ),
    );
  }

  Future<void> _showSafety(BuildContext context, AppLocalizations l10n) {
    return showAppDialog<void>(
      context: context,
      title: l10n.browserSafetyTitle,
      icon: Icons.shield_outlined,
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonDone),
        ),
      ],
      child: Text(
        l10n.browserSafetyBody,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.colors.textSecondary,
          height: 1.55,
        ),
      ),
    );
  }
}

class _BrowserUnsupported extends StatelessWidget {
  const _BrowserUnsupported({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(
                  Icons.open_in_browser_rounded,
                  size: 42,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                l10n.browserExternal,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.browserDesktopNote,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: () => openExternalLink(url),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(l10n.browserOpen),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrowserStart extends StatelessWidget {
  const _BrowserStart({required this.onOpen, required this.url});

  final ValueChanged<String> onOpen;
  final String url;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(
                  Icons.public_rounded,
                  size: 42,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                l10n.browserAddressHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.browserSafetyBody,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: () => onOpen(url),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(l10n.browserOpen),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
