import 'dart:js_interop';
import 'dart:ui' show PointerDeviceKind;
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

void enemyHitFeedback() => _vibrate(28.toJS);
void playerHitFeedback() => _vibrate(55.toJS);
void victoryFeedback() => _vibrate([28.toJS, 55.toJS, 65.toJS].toJS);
void defeatFeedback() => _vibrate([85.toJS, 60.toJS, 35.toJS].toJS);

void _vibrate(JSAny pattern) {
  if (_canVibrate && !web.document.hidden) {
    web.window.navigator.vibrate(pattern);
  }
}

Widget hapticSurface(Widget child) {
  if (_canVibrate) {
    return Listener(
      onPointerDown: (event) {
        if (event.kind == PointerDeviceKind.touch) _vibrate(12.toJS);
      },
      child: child,
    );
  }
  if (!_useSwitch) return child;
  return Stack(
    fit: StackFit.passthrough,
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
