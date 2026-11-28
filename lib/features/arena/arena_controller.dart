import 'logic/duel.dart';
import 'logic/arena_rules.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:contact_duel/common/haptics/haptics_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contact_duel/features/arena/data/progress_store.dart';

import 'music_controller.dart';

final trueModeProvider = NotifierProvider<SavedUnlock, bool>(
  () => SavedUnlock('trueModeUnlocked'),
);
final prizeProvider = NotifierProvider<SavedUnlock, bool>(
  () => SavedUnlock('prizeUnlocked'),
);

class SavedUnlock extends Notifier<bool> {
  SavedUnlock(this.key);
  final String key;

  @override
  bool build() {
    unawaited(_restore());
    return false;
  }

  Future<void> _restore() async {
    try {
      final unlocked = await ref.read(progressStoreProvider).read(key);
      if (ref.mounted && unlocked) state = true;
    } catch (error) {
      debugPrint('Could not restore $key: $error');
    }
  }

  Future<void> unlock() async {
    if (state) return;
    state = true;
    try {
      await ref.read(progressStoreProvider).write(key, true);
    } catch (error) {
      debugPrint('Could not save $key: $error');
    }
  }
}

final screenReadyProvider = NotifierProvider.autoDispose<ScreenGate, bool>(
  ScreenGate.new,
);

class ScreenGate extends Notifier<bool> {
  @override
  bool build() => false;
  void reset() => state = false;
  void finishFade() => state = true;
}

final unlockNoticeProvider = NotifierProvider<UnlockNotice, bool>(
  UnlockNotice.new,
);

class UnlockNotice extends Notifier<bool> {
  @override
  bool build() => false;
  void show() => state = true;
  void clear() => state = false;
}

final duelProvider = Provider.autoDispose<Duel>((ref) {
  ref.read(musicMutedProvider);
  final haptics = ref.watch(hapticsControllerProvider);
  final game = Duel(
    onEnemyHit: haptics.enemyHit,
    onPlayerHit: haptics.playerHit,
  );
  void onPhaseChanged() {
    if (!game.playing) ref.read(screenReadyProvider.notifier).reset();
    if (game.phase.value == DuelPhase.ready) ref.read(scoreProvider).stop();
    if (game.phase.value == DuelPhase.solo) {
      ref.read(unlockNoticeProvider.notifier).clear();
      ref.read(scoreProvider).start(trueMode: game.trueMode);
    }
    if (game.phase.value == DuelPhase.pair) {
      ref.read(scoreProvider).enterPair();
    }
    if (game.phase.value == DuelPhase.lost) haptics.defeat();
    if (game.phase.value == DuelPhase.won) {
      haptics.victory();
      unawaited(ref.read(prizeProvider.notifier).unlock());
    }
    if (game.phase.value == DuelPhase.won &&
        !game.tookDamage &&
        !game.trueMode &&
        !ref.read(trueModeProvider)) {
      ref.read(unlockNoticeProvider.notifier).show();
      unawaited(ref.read(trueModeProvider.notifier).unlock());
    }
  }

  game.phase.addListener(onPhaseChanged);
  ref.onDispose(() {
    game.phase.removeListener(onPhaseChanged);
    game.phase.dispose();
    game.health.dispose();
  });
  return game;
});
typedef DuelHud = ({DuelPhase phase, int health});
final duelHudProvider =
    NotifierProvider.autoDispose<DuelHudController, DuelHud>(
      DuelHudController.new,
    );

class DuelHudController extends Notifier<DuelHud> {
  @override
  DuelHud build() {
    final game = ref.watch(duelProvider);
    DuelHud snapshot() => (phase: game.phase.value, health: game.lives);
    void sync() {
      state = snapshot();
    }

    game.phase.addListener(sync);
    game.health.addListener(sync);
    ref.onDispose(() {
      game.phase.removeListener(sync);
      game.health.removeListener(sync);
    });
    return snapshot();
  }
}
