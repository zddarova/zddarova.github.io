import 'logic/duel.dart';
import 'logic/arena_rules.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contact_duel/features/arena/data/progress_store.dart';
import 'package:contact_duel/features/arena/data/score.dart';

final progressStoreProvider = Provider((ref) => ProgressStore());
final trueModeProvider = NotifierProvider<TrueModeUnlock, bool>(
  TrueModeUnlock.new,
);

class TrueModeUnlock extends Notifier<bool> {
  @override
  bool build() {
    unawaited(_restore());
    return false;
  }

  Future<void> _restore() async {
    try {
      final unlocked = await ref.read(progressStoreProvider).isUnlocked();
      if (ref.mounted && unlocked) state = true;
    } catch (error) {
      debugPrint('Could not load True mode preference: $error');
    }
  }

  Future<void> unlock() async {
    if (state) return;
    state = true;
    try {
      await ref.read(progressStoreProvider).unlock();
    } catch (error) {
      debugPrint('Could not save True mode preference: $error');
    }
  }
}

final scoreProvider = Provider((ref) {
  final score = ArenaScore();
  ref.onDispose(score.dispose);
  return score;
});
final musicMutedProvider = NotifierProvider<MusicMuted, bool>(MusicMuted.new);

class MusicMuted extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() {
    state = !state;
    ref.read(scoreProvider).setMuted(state);
  }
}

final screenReadyProvider = NotifierProvider.autoDispose<ScreenGate, bool>(
  ScreenGate.new,
);

class ScreenGate extends Notifier<bool> {
  Timer? _timer;
  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    _schedule();
    return false;
  }

  void delay() {
    state = false;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 1), () => state = true);
  }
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
  final game = Duel();
  void onPhaseChanged() {
    if (game.phase.value == DuelPhase.solo) {
      ref.read(unlockNoticeProvider.notifier).clear();
      ref.read(scoreProvider).start();
    }
    if (game.phase.value == DuelPhase.pair) {
      ref.read(scoreProvider).enterPair(trueMode: game.trueMode);
    }
    if (game.phase.value == DuelPhase.won &&
        !game.tookDamage &&
        !game.trueMode &&
        !ref.read(trueModeProvider)) {
      ref.read(unlockNoticeProvider.notifier).show();
      unawaited(ref.read(trueModeProvider.notifier).unlock());
    }
    if (!game.playing) ref.read(screenReadyProvider.notifier).delay();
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
