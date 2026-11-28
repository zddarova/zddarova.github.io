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
  bool _playing = false;

  void update({required bool playing, required bool pair}) {
    if (pair && _playing && _layers.last.volume == 0) {
      _layers.last.currentTime = _layers.first.currentTime;
    }
    _layers.first.volume = .48;
    _layers.last.volume = pair ? .48 : 0;
    if (_playing == playing) return;
    _playing = playing;
    for (final layer in _layers) {
      if (playing) {
        layer.currentTime = 0;
        layer.play().toDart.catchError((Object _) => null);
      } else {
        layer.pause();
      }
    }
  }

  void dispose() => update(playing: false, pair: false);
}
