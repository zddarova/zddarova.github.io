import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'haptics_controller.dart';
import 'haptics_stub.dart'
    if (dart.library.js_interop) 'haptics_web.dart'
    as platform;

export 'haptics_controller.dart';

class HapticSurface extends ConsumerWidget {
  const HapticSurface(this.child, {super.key});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(hapticsControllerProvider);
    return switch (controller.mode) {
      HapticsMode.vibrate => Listener(
        onPointerDown: (event) {
          if (event.kind == PointerDeviceKind.touch) controller.press();
        },
        child: child,
      ),
      HapticsMode.webKitSwitch => platform.switchSurface(child),
      HapticsMode.none => child,
    };
  }
}
