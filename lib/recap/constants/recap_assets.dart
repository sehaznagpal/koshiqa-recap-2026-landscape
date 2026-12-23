abstract final class RecapAssets {
  static const String _root = 'assets/recap';
  static const String landDay = '$_root/recap_land_day.webp';
  static const String landGolden = '$_root/recap_land_golden.webp';
  static const String cloudDay = '$_root/recap_cloud_day.webp';
  static const String cloudGolden = '$_root/recap_cloud_golden.webp';
  static const String sunGolden = '$_root/recap_sun_golden.webp';
  static const String consoleBody = '$_root/recap_console_body.webp';
  static const String consoleButton = '$_root/recap_console_button.webp';
  static const String consoleButtonPressed =
      '$_root/recap_console_button_pressed.webp';
  static const String dpad = '$_root/recap_console_dpad.webp';
  static String dpadHeld(String direction) =>
      '$_root/recap_console_dpad_$direction.webp';
  static String torty(String view) => '$_root/recap_torty_$view.webp';
}
