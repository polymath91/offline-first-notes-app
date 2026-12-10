/// Static build identity (kept separate from plugin lookups so About and the
/// splash can render before platform channels are ready).
abstract final class AppInfo {
  static const String name = 'MyNotes';
  static const String version = '1.0.0';
  static const String buildNumber = '1';
  static const String versionLabel = 'Version $version ($buildNumber)';
  static const String supportEmail = 'hello@mynotes.local';
  static const String packageId = 'com.mynotes.easynotes_clone';
  static const String website = 'https://example.com/';
  static const String shareLink = 'https://example.com/mynotes';
  static const String storeUrl =
      'https://play.google.com/store/apps/details?id=$packageId';
  static const String copyright =
      '© 2026 MyNotes. Made for people who think in lists, sketches, and small notes.';
}
