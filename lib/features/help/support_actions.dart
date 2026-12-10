import 'package:url_launcher/url_launcher.dart';

import '../../app/app_info.dart';

/// Opens an http(s) link outside the app.
Future<bool> openExternalLink(String url) async {
  final Uri? uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) {
    return false;
  }
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Opens the system mail composer. Returns false when no mail app is present.
Future<bool> sendSupportEmail({
  required String subject,
  required String body,
}) async {
  final Uri uri = Uri.parse(
    'mailto:${AppInfo.supportEmail}'
    '?subject=${Uri.encodeComponent(subject)}'
    '&body=${Uri.encodeComponent(body)}',
  );
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// Tries the Play Store app first, then the web listing.
Future<bool> openStoreListing() async {
  final Uri market = Uri.parse('market://details?id=${AppInfo.packageId}');
  try {
    if (await launchUrl(market, mode: LaunchMode.externalApplication)) {
      return true;
    }
  } on Object {
    // Fall through to the web listing.
  }
  return openExternalLink(AppInfo.storeUrl);
}
