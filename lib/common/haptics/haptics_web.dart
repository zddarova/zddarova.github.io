import 'dart:js_interop';
import 'dart:ui' show PointerDeviceKind;
import 'dart:js_interop_unsafe';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _canVibrate = web.window.navigator
    .getProperty<JSAny?>('vibrate'.toJS)
    .typeofEquals('function');
final _useSwitch =
    !_canVibrate &&
    web.window.navigator.maxTouchPoints > 0 &&
    web.HTMLInputElement().has('switch');

void enemyHitFeedback() => _vibrate(28.toJS);
void playerHitFeedback() => _vibrate(55.toJS);
void victoryFeedback() => _vibrate([28.toJS, 55.toJS, 65.toJS].toJS);
void defeatFeedback() => _vibrate([85.toJS, 60.toJS, 35.toJS].toJS);

void _vibrate(JSAny pattern) {
  if (_canVibrate && !web.document.hidden) {
    web.window.navigator.vibrate(pattern);
  }
}

// Older WebKit versions may emit their switch tick during a user gesture.
// Keep the switch outside the hit area so lifting the finger cannot toggle it.
void _pressFeedback() {
  if (web.document.hidden) return;
  if (_canVibrate) {
    _vibrate(12.toJS);
    return;
  }
  final label = web.HTMLLabelElement()
    ..setAttribute('aria-hidden', 'true')
    ..style.cssText =
        'position:fixed;left:-100px;opacity:0;pointer-events:none;'
    ..append(
      web.HTMLInputElement()
        ..type = 'checkbox'
        ..setAttribute('switch', '')
        ..tabIndex = -1,
    );
  web.document.body?.append(label);
  try {
    label.click();
  } finally {
    label.remove();
  }
}

Widget hapticSurface(Widget child, {bool allowSwitch = true}) {
  if (!_canVibrate && (!allowSwitch || !_useSwitch)) return child;
  return Listener(
    onPointerDown: (event) {
      if (event.kind == PointerDeviceKind.touch) _pressFeedback();
    },
    child: child,
  );
}
