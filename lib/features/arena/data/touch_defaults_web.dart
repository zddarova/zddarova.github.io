import 'dart:js_interop';

import 'package:web/web.dart' as web;

// Flutter receives pointer events. Cancel only the browser's touch gesture on
// the control pad, allowing normal scrolling and selection everywhere else.
void Function() suppressTouchDefaults(
  bool Function(double, double) hitsControl,
) {
  final listener = ((web.TouchEvent event) {
    final target = event.target;
    if (target != null &&
        target.isA<web.Element>() &&
        (target as web.Element).closest('[data-arena-haptic]') != null) {
      return;
    }
    for (var i = 0; i < event.changedTouches.length; i++) {
      final touch = event.changedTouches.item(i);
      if (touch != null &&
          hitsControl(touch.clientX.toDouble(), touch.clientY.toDouble())) {
        event.preventDefault();
        return;
      }
    }
  }).toJS;
  final options = web.AddEventListenerOptions(capture: true, passive: false);
  web.document.addEventListener('touchstart', listener, options);
  return () =>
      web.document.removeEventListener('touchstart', listener, true.toJS);
}
