enum DeviceScreenType { mobile, tablet, desktop }

class AppBreakpoints {
  static const double mobileMax = 599;
  static const double tabletMax = 1023;
  static const double desktopMin = 1024;
  static const double maxContentWidth = 1360;
  static const double sidebarExpandedWidth = 240;
  static const double sidebarCollapsedWidth = 72;

  static DeviceScreenType resolve(double width) {
    if (width <= mobileMax) {
      return DeviceScreenType.mobile;
    }
    if (width <= tabletMax) {
      return DeviceScreenType.tablet;
    }
    return DeviceScreenType.desktop;
  }

  static bool isMobile(double width) => width <= mobileMax;
  static bool isTablet(double width) => width > mobileMax && width <= tabletMax;
  static bool isDesktop(double width) => width >= desktopMin;
}
