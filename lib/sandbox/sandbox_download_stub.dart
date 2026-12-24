import 'package:flutter/foundation.dart';

/// SANDBOX ONLY: off the web there is nowhere to download to.
void sandboxDownload(Uint8List png) =>
    debugPrint('share: ${png.length} bytes');

void sandboxGoHome() {}
