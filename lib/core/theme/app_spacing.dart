/// Spacing scale derived from a 4 dp base.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double massive = 48;

  /// Page gutters: 16 dp on phones, 24–32 dp on tablets.
  static const double pagePhone = 16;
  static const double pageTablet = 32;

  static const double cardPadding = 20;
  static const double minTouchTarget = 48;

  /// Wide breakpoint where the drawer becomes a persistent sidebar.
  static const double tabletBreakpoint = 900;
  static const double sidebarWidth = 300;

  /// Measured side margin for dialogs and sheets.
  static const double dialogMargin = 24;
  static const double dialogMaxWidth = 560;
}
