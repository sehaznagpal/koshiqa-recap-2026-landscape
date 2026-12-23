abstract final class RecapAssets {
  static const String _root = 'assets/recap';
  static const String landDay = '$_root/recap_land_day.webp';
  static const String landGolden = '$_root/recap_land_golden.webp';
  static const String cloudDay = '$_root/recap_cloud_day.webp';
  static const String cloudGolden = '$_root/recap_cloud_golden.webp';
  static const String sunGolden = '$_root/recap_sun_golden.webp';
  static String torty(String view) => '$_root/recap_torty_$view.webp';
}
