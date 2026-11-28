import 'dart:js_interop';

import 'package:web/web.dart' as web;

({Set<int> buttons, double axis})? readPad() {
  if (web.document.hidden || !web.document.hasFocus()) return null;
  final pads = web.window.navigator.getGamepads().toDart;
  for (final pad in pads) {
    if (pad == null || !pad.connected || pad.mapping != 'standard') continue;
    final buttons = pad.buttons.toDart;
    final axes = pad.axes.toDart;
    return (
      buttons: {
        for (int i = 0; i < buttons.length; i++)
          if (buttons[i].pressed) i,
      },
      axis: axes.isEmpty ? 0 : axes.first.toDartDouble,
    );
  }
  return null;
}
