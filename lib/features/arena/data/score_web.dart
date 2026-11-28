import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

class ArenaScore {
  ArenaScore() {
    _subscriptions.addAll([
      web.document.onVisibilityChange.listen((_) => _updateVisibility()),
      const web.EventStreamProvider<web.Event>('pagehide')
          .forTarget(web.window)
          .listen((_) => _setVisible(false)),
      const web.EventStreamProvider<web.Event>('pageshow')
          .forTarget(web.window)
          .listen((_) => _updateVisibility()),
      const web.EventStreamProvider<web.Event>('blur')
          .forTarget(web.window)
          .listen((_) => _setVisible(false)),
      const web.EventStreamProvider<web.Event>('focus')
          .forTarget(web.window)
          .listen((_) => _updateVisibility()),
    ]);
  }
  final _subscriptions = <StreamSubscription<web.Event>>[];
  final _mix = <AudioPlayer, double>{};
  bool _visible = !web.document.hidden;
  bool _muted = false;
  int _generation = 0;
  Timer? _fade;

  void _updateVisibility() =>
      _setVisible(!web.document.hidden && web.document.hasFocus());
  void _setVisible(bool visible) {
    if (_visible == visible) return;
    _visible = visible;
    for (final player in _mix.keys) {
      _run(visible ? player.resume() : player.pause());
    }
  }

  void _run(Future<void> operation) {
    unawaited(
      operation.catchError((Object error) {
        debugPrint('Score: $error');
      }),
    );
  }

  void start() {
    _clear();
    _run(_play('pulse', ++_generation));
  }

  void enterPair({required bool trueMode}) =>
      _run(_play(trueMode ? 'trio' : 'duet', ++_generation));

  Future<void> _play(String track, int generation) async {
    final player = AudioPlayer();
    bool adopted = false;
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setSource(
        UrlSource(Uri.base.resolve('audio/$track.mp3').toString()),
      );
      if (generation != _generation) return;
      final previous = _mix.keys.firstOrNull;
      if (previous != null) {
        final position = await previous.getCurrentPosition();
        if (position != null && position > Duration.zero) {
          await player.seek(position);
        }
      }
      if (generation != _generation) return;
      _mix[player] = previous == null ? 1 : 0;
      adopted = true;
      await _volume(player);
      if (generation != _generation) return;
      if (_visible) await player.resume();
      if (generation != _generation) return;
      if (!_visible) await player.pause();
      if (previous == null || generation != _generation) return;
      int step = 0;
      _fade = Timer.periodic(const Duration(milliseconds: 25), (timer) {
        if (!_visible) return;
        final progress = ++step / 26;
        _mix[previous] = 1 - progress;
        _mix[player] = progress;
        _run(_volume(previous));
        _run(_volume(player));
        if (step == 26) {
          timer.cancel();
          _mix.remove(previous);
          _run(previous.dispose());
        }
      });
    } finally {
      if (!adopted) {
        await player.dispose();
      }
    }
  }

  Future<void> _volume(AudioPlayer p) =>
      p.setVolume(_muted ? 0 : .48 * _mix[p]!);
  void setMuted(bool muted) {
    _muted = muted;
    for (final p in _mix.keys) {
      _run(_volume(p));
    }
  }

  void _clear() {
    _fade?.cancel();
    for (final p in _mix.keys) {
      _run(p.dispose());
    }
    _mix.clear();
  }

  void dispose() {
    _generation++;
    _clear();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}
