/// Layout constants for the dashboard
class DashboardConstants {
  /// Banner height as a ratio of screen height (4/10 = 40%)
  static const double bannerHeightRatio = 0.4;

  /// Aspect ratio for clip thumbnails (4:3)
  static const double clipAspectRatio = 4.0 / 3.0;

  /// Padding and spacing values
  static const double sectionVerticalPadding = 16.0;
  static const double channelHorizontalPadding = 16.0;
  static const double itemHorizontalPadding = 8.0;
  static const double itemVerticalPadding = 4.0;

  /// Channel name text style size
  static const double channelNameFontSize = 18.0;

  /// Live badge styling
  static const double liveBadgeFontSize = 12.0;
  static const double liveBadgePadding = 6.0;

  /// Clip card width calculation
  /// For responsive design, width is calculated based on aspect ratio and available space
  static const double clipCardHeight = 160.0;
}
