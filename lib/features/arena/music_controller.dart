import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/progress_store.dart';
import 'data/score.dart';

final scoreProvider = Provider((ref) {
  final score = ArenaScore()..setMuted(true);
  ref.onDispose(score.dispose);
  return score;
});
final musicMutedProvider = NotifierProvider<MusicMuted, bool>(MusicMuted.new);

class MusicMuted extends Notifier<bool> {
  static const key = 'musicMuted';
  bool _changed = false;
  @override
  bool build() {
    unawaited(_restore());
    return false;
  }

  Future<void> _restore() async {
    var muted = false;
    try {
      muted = await ref.read(progressStoreProvider).read(key);
    } catch (error) {
      debugPrint('Could not restore music setting: $error');
    }
    if (!ref.mounted || _changed) return;
    state = muted;
    ref.read(scoreProvider).setMuted(muted);
  }

  Future<void> toggle() async {
    _changed = true;
    state = !state;
    ref.read(scoreProvider).setMuted(state);
    try {
      await ref.read(progressStoreProvider).write(key, state);
    } catch (error) {
      debugPrint('Could not save music setting: $error');
    }
  }
}
