import 'dart:js_interop';
import 'package:web/web.dart' as web;

class UsageVisibility {
  UsageVisibility(this.onChanged) {
    _listener = ((web.Event _) => onChanged(visible)).toJS;
    _hideListener = ((web.Event _) => onChanged(false)).toJS;
    web.document.addEventListener('visibilitychange', _listener);
    web.window.addEventListener('focus', _listener);
    web.window.addEventListener('blur', _listener);
    web.window.addEventListener('pagehide', _hideListener);
  }
  final void Function(bool) onChanged;
  late final JSFunction _listener;
  late final JSFunction _hideListener;
  bool get visible =>
      web.document.visibilityState == 'visible' && web.document.hasFocus();
  void dispose() {
    web.document.removeEventListener('visibilitychange', _listener);
    web.window.removeEventListener('focus', _listener);
    web.window.removeEventListener('blur', _listener);
    web.window.removeEventListener('pagehide', _hideListener);
  }
}
