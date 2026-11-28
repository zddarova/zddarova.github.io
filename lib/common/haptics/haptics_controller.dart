import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'haptics_stub.dart'
    if (dart.library.js_interop) 'haptics_web.dart'
    as platform;

enum HapticsMode { vibrate, webKitSwitch, none }

final hapticsControllerProvider = Provider(
  (ref) => HapticsController(
    canVibrate: platform.canVibrate,
    canUseSwitch: platform.canUseSwitch,
  ),
);

class HapticsController {
  HapticsController({required bool canVibrate, required bool canUseSwitch})
    : mode = canVibrate
          ? HapticsMode.vibrate
          : canUseSwitch
          ? HapticsMode.webKitSwitch
          : HapticsMode.none;

  final HapticsMode mode;

  void press() => _play(const [12]);
  void enemyHit() => _play(const [28]);
  void playerHit() => _play(const [55]);
  void victory() => _play(const [28, 55, 65]);
  void defeat() => _play(const [85, 60, 35]);

  void _play(List<int> pattern) {
    switch (mode) {
      case HapticsMode.vibrate:
        platform.vibrate(pattern);
      case HapticsMode.webKitSwitch:
        platform.trySwitchTick();
      case HapticsMode.none:
        return;
    }
  }
}
