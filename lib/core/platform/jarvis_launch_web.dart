import 'dart:js_interop';

@JS('jarvisTakeRequest')
external JSString _take();
@JS('jarvisHasRequest')
external JSBoolean _has();

String takeJarvisRequest() {
  try { return _take().toDart; } catch (_) { return ''; }
}
bool hasJarvisRequest() {
  try { return _has().toDart; } catch (_) { return false; }
}
