import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final canVibrate = web.window.navigator
    .getProperty<JSAny?>('vibrate'.toJS)
    .typeofEquals('function');
final canUseSwitch =
    web.window.navigator.maxTouchPoints > 0 &&
    web.HTMLInputElement().has('switch');

void vibrate(List<int> pattern) {
  if (web.document.hidden) return;
  web.window.navigator.vibrate(
    pattern.length == 1
        ? pattern.first.toJS
        : pattern.map((value) => value.toJS).toList().toJS,
  );
}

web.HTMLInputElement _switch() => web.HTMLInputElement()
  ..type = 'checkbox'
  ..setAttribute('switch', '')
  ..tabIndex = -1;

void trySwitchTick() {
  if (web.document.hidden) return;
  // Request one tick for a press or a combat event. Older WebKit may honor it;
  // newer versions can silently ignore it. Never synthesize a pulse train.
  final label = web.HTMLLabelElement()
    ..setAttribute('aria-hidden', 'true')
    ..style.cssText =
        'position:fixed;left:-100px;opacity:0;pointer-events:none;'
    ..append(_switch());
  final focused = web.document.activeElement;
  web.document.body?.append(label);
  try {
    label.click();
  } finally {
    final movedFocus = label.contains(web.document.activeElement);
    label.remove();
    if (movedFocus && focused != null && focused.isA<web.HTMLElement>()) {
      (focused as web.HTMLElement).focus(web.FocusOptions(preventScroll: true));
    }
  }
}

Widget switchSurface(Widget child) {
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
              _switch()
                ..style.cssText = 'position:absolute;pointer-events:none;',
            );
          },
        ),
      ),
    ],
  );
}
