abstract final class RecapAssets {
  static const String _root = 'assets/recap';
  static const String consoleBody = '$_root/recap_console_body.svg';
  static const String dpad = '$_root/recap_console_dpad.png';

  /// A key's frames: six depths across, at rest colours then lit.
  static String dpadKey(String direction) =>
      '$_root/recap_console_dpad_$direction.png';
  static const String buttonO = '$_root/recap_console_o.png';
  static const String buttonOKey = '$_root/recap_console_o_keys.png';
  static String torty(String pose) => '$_root/recap_torty_$pose.png';
  static String item(String name) => '$_root/recap_$name.png';
  /// A pre-rendered depth layer, named as in [RecapArt.depthLayers].
  static String depth(String name) => '$_root/recap_$name.png';
  static String svg(String name) => '$_root/recap_$name.svg';
}
