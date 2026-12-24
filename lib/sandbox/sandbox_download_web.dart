import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// SANDBOX ONLY: leaves the app for the static index.
void sandboxGoHome() => web.window.location.replace('/');

/// SANDBOX ONLY: saves the card from the browser.
void sandboxDownload(Uint8List png) {
  final blob = web.Blob(
      [png.toJS].toJS, web.BlobPropertyBag(type: 'image/png'));
  final url = web.URL.createObjectURL(blob);
  web.HTMLAnchorElement()
    ..href = url
    ..download = 'koshiqa-recap-2026.png'
    ..click();
  web.URL.revokeObjectURL(url);
}
