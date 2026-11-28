import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'arena_controller.dart';
import 'logic/arena_rules.dart';

enum VictoryMenuPosition { overlay, below, beside }

enum ControlDisplay { touch, keyboard, gamepad, hidden }

final gamepadActiveProvider = NotifierProvider<GamepadActive, bool>(
  GamepadActive.new,
);

class GamepadActive extends Notifier<bool> {
  @override
  bool build() => false;
  void setActive(bool active) {
    if (state != active) state = active;
  }
}

typedef ArenaViewport = ({
  double width,
  double height,
  TargetPlatform platform,
});
typedef ArenaLayout = ({
  ControlDisplay controls,
  double inset,
  double arenaMaxWidth,
  double controlGap,
  double touchKeySize,
  VictoryMenuPosition victoryMenu,
});

final arenaLayoutProvider = Provider.autoDispose
    .family<ArenaLayout, ArenaViewport>((ref, viewport) {
      final phase = ref.watch(duelHudProvider.select((hud) => hud.phase));
      final mobile =
          viewport.width < 700 ||
          viewport.platform == TargetPlatform.iOS ||
          viewport.platform == TargetPlatform.android ||
          (viewport.height < 520 && viewport.width < 1000);
      final playing = phase == DuelPhase.solo || phase == DuelPhase.pair;
      final controls = ref.watch(gamepadActiveProvider)
          ? ControlDisplay.gamepad
          : !mobile
          ? ControlDisplay.keyboard
          : playing
          ? ControlDisplay.touch
          : ControlDisplay.hidden;
      final landscape = viewport.width > viewport.height;
      final inset = mobile ? 8.0 : 16.0;
      final touchKeySize = math.min(
        landscape ? 80.0 : 96.0,
        (viewport.width - 2 * inset - 24) / 4,
      );
      return (
        touchKeySize: touchKeySize,
        victoryMenu: mobile && phase == DuelPhase.won
            ? (landscape
                  ? VictoryMenuPosition.beside
                  : VictoryMenuPosition.below)
            : VictoryMenuPosition.overlay,
        controls: controls,
        inset: inset,
        arenaMaxWidth: controls == ControlDisplay.touch && landscape
            ? math.max(
                120.0,
                (viewport.height - 2 * inset - 2 * touchKeySize - 14) * 16 / 9,
              )
            : double.infinity,
        controlGap: landscape ? 8.0 : (viewport.height * .10).clamp(20.0, 85.0),
      );
    });
