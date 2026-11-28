import 'dart:js_interop';

import 'package:web/web.dart' as web;

class ArenaScore {
  final _layers = ['pulse', 'counterpoint']
      .map(
        (name) => web.HTMLAudioElement()
          ..src = 'audio/$name.mp3'
          ..loop = true,
      )
      .toList();

  void start() {
    _layers.first.volume = .48;
    _layers.last.volume = 0;
    for (final layer in _layers) {
      layer.currentTime = 0;
      layer.play().toDart.catchError((Object _) => null);
    }
  }

  void enterPair() {
    _layers.last.currentTime = _layers.first.currentTime;
    _layers.last.volume = .48;
  }

  void setMuted(bool muted) {
    for (final layer in _layers) {
      layer.muted = muted;
    }
  }

  void dispose() {
    for (final layer in _layers) {
      layer.pause();
    }
  }
}
