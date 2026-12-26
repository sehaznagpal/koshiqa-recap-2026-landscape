import 'package:web/web.dart';

/// SANDBOX ONLY: the sound choices, kept in this browser.
String? sandboxRead(String key) => window.localStorage.getItem(key);
void sandboxWrite(String key, String value) =>
    window.localStorage.setItem(key, value);
