import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'haptics_stub.dart'
    if (dart.library.js_interop) 'haptics_web.dart'
    as platform;

final hapticsControllerProvider = Provider((ref) => HapticsController());

class HapticsController {
  void enemyHit() => platform.vibrate(const [28]);
  void playerHit() => platform.vibrate(const [55]);
  void victory() => platform.vibrate(const [28, 55, 65]);
  void defeat() => platform.vibrate(const [85, 60, 35]);
}
