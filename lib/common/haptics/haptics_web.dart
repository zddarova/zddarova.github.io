import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

final _canVibrate = web.window.navigator
    .getProperty<JSAny?>('vibrate'.toJS)
    .typeofEquals('function');

void vibrate(List<int> pattern) {
  if (!_canVibrate || web.document.hidden) return;
  web.window.navigator.vibrate(
    pattern.length == 1
        ? pattern.first.toJS
        : pattern.map((value) => value.toJS).toList().toJS,
  );
}
