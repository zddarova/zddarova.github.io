import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _canVibrate = web.window.navigator
    .getProperty<JSAny?>('vibrate'.toJS)
    .typeofEquals('function');
final _useSwitch =
    !_canVibrate &&
    web.window.navigator.maxTouchPoints > 0 &&
    web.HTMLInputElement().has('switch');

void pulseOnTouch() {
  if (_canVibrate && !web.document.hidden) {
    web.window.navigator.vibrate(12.toJS);
  }
}

Widget hapticSurface(Widget child) {
  if (!_useSwitch) return child;
  return Stack(
    children: [
      child,
      Positioned.fill(
        child: HtmlElementView.fromTagName(
          tagName: 'label',
          hitTestBehavior: PlatformViewHitTestBehavior.transparent,
          onElementCreated: (element) {
            final label = element as web.HTMLLabelElement;
            // WebKit delivers its system tick on a direct tap of the switch or
            // its label. Flutter handles down/up independently, including holds.
            label
              ..setAttribute('data-arena-haptic', '')
              ..setAttribute('aria-hidden', 'true')
              ..style.cssText =
                  'display:block;width:100%;height:100%;opacity:0;'
                  'touch-action:none;user-select:none;-webkit-user-select:none;'
                  '-webkit-touch-callout:none;';
            label.append(
              web.HTMLInputElement()
                ..type = 'checkbox'
                ..setAttribute('switch', '')
                ..tabIndex = -1
                ..style.cssText = 'position:absolute;pointer-events:none;',
            );
          },
        ),
      ),
    ],
  );
}
