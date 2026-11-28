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
  AudioPlayer? _current;
  double _gain = 1;
  bool _visible = !web.document.hidden;
  bool _muted = false;
  int _generation = 0;

  void _updateVisibility() =>
      _setVisible(!web.document.hidden && web.document.hasFocus());
  void _setVisible(bool visible) {
    if (_visible == visible) return;
    _visible = visible;
    final player = _current;
    if (player != null) {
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

  // Each WAV is 32 beats at 126 BPM. Hand off during the quiet tail of a note.
  static const _halfBeatUs = 60000000 / (126 * 2);
  static const _loopFrames = 336000;
  static const _sampleRate = 22050;

  Future<void> _play(String track, int generation) async {
    final next = AudioPlayer();
    var adopted = false;
    try {
      await next.setReleaseMode(ReleaseMode.loop);
      await next.setSource(
        UrlSource(Uri.base.resolve('audio/$track.wav').toString()),
      );
      if (generation != _generation) return;
      final previous = _current;
      if (previous != null) {
        final position = await previous.getCurrentPosition() ?? Duration.zero;
        if (generation != _generation) return;
        final beat = (position.inMicroseconds / _halfBeatUs).floor() + 1;
        final edgeUs = (beat * _halfBeatUs).round();
        final loopUs = (_loopFrames * 1000000 / _sampleRate).round();
        await next.seek(Duration(microseconds: edgeUs % loopUs));
        if (generation != _generation) return;
        // Seek and buffer while the previous mix is still audible.
        final now = await previous.getCurrentPosition() ?? position;
        final waitUs = edgeUs - now.inMicroseconds - 32000;
        if (waitUs > 0 && waitUs < _halfBeatUs && _visible) {
          await Future<void>.delayed(Duration(microseconds: waitUs));
        }
        if (generation != _generation) return;
        await _ramp(previous, from: 1, to: 0, generation: generation);
        if (generation != _generation) return;
        await previous.pause();
        if (generation != _generation) return;
        // Remove from visibility handling before disposing the outgoing player.
        _current = null;
        _run(previous.dispose());
      }
      _current = next;
      adopted = true;
      _gain = previous == null ? 1 : 0;
      await _volume(next);
      if (generation != _generation) return;
      if (_visible) await next.resume();
      if (generation != _generation) return;
      if (!_visible) await next.pause();
      if (previous != null) {
        await _ramp(next, from: 0, to: 1, generation: generation);
      }
    } finally {
      if (!adopted) await next.dispose();
    }
  }

  Future<void> _ramp(
    AudioPlayer player, {
    required double from,
    required double to,
    required int generation,
  }) async {
    for (var i = 1; i <= 8; i++) {
      if (generation != _generation) return;
      _gain = from + (to - from) * i / 8;
      await _volume(player);
      if (i < 8) await Future<void>.delayed(const Duration(milliseconds: 4));
    }
  }

  Future<void> _volume(AudioPlayer p) => p.setVolume(_muted ? 0 : .48 * _gain);
  void setMuted(bool muted) {
    _muted = muted;
    final player = _current;
    if (player != null) _run(_volume(player));
  }

  void _clear() {
    final player = _current;
    _current = null;
    if (player != null) _run(player.dispose());
  }

  void dispose() {
    _generation++;
    _clear();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}
