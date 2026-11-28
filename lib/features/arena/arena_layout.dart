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
  double? arenaTop,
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

      final controls = ref.watch(gamepadActiveProvider)
          ? ControlDisplay.gamepad
          : !mobile
          ? ControlDisplay.keyboard
          : ControlDisplay.touch;
      final landscape = viewport.width > viewport.height;
      final inset = mobile ? 8.0 : 16.0;
      final available = viewport.width - 2 * inset;
      final keyArea = landscape ? available * .48 : available;
      final touchKeySize = math.min(
        viewport.width * 96 / 440,
        (keyArea - 12 - keyArea * .06) / 4,
      );
      final gap = landscape ? 8.0 : (viewport.height * .10).clamp(20.0, 85.0);
      final arenaWidth = landscape
          ? math.min(available * .48, (viewport.height - 2 * inset) * 16 / 9)
          : available;
      final battleHeight = landscape
          ? math.max(arenaWidth * 9 / 16, 2 * touchKeySize + 6)
          : arenaWidth * 9 / 16 + gap + 2 * touchKeySize + 6;
      return (
        arenaTop: mobile
            ? math.max(
                0.0,
                math.min(
                  landscape ? viewport.height * .10 : double.infinity,
                  (viewport.height - 2 * inset - battleHeight) / 2,
                ),
              )
            : null,
        touchKeySize: touchKeySize,
        victoryMenu: mobile && landscape
            ? VictoryMenuPosition.beside
            : mobile && phase == DuelPhase.won
            ? VictoryMenuPosition.below
            : VictoryMenuPosition.overlay,
        controls: controls,
        inset: inset,
        arenaMaxWidth: mobile ? arenaWidth : double.infinity,
        controlGap: gap,
      );
    });
