abstract final class RecapAssets {
  static const String _root = 'assets/recap';
  static const String consoleBody = '$_root/recap_console_body.svg';
  static const String consolePill = '$_root/recap_console_pill.svg';
  static const String consoleButton = '$_root/recap_console_button.png';
  static const String consoleButtonPressed =
      '$_root/recap_console_button_pressed.png';
  static const String dpad = '$_root/recap_console_dpad.png';
  static String dpadHeld(String direction) =>
      '$_root/recap_console_dpad_$direction.png';
  static String torty(String pose) => '$_root/recap_torty_$pose.png';
  static String walker(int frame) => '$_root/recap_walker_walk$frame.png';
  static String item(String name) => '$_root/recap_$name.png';
  static String svg(String name) => '$_root/recap_$name.svg';
}
