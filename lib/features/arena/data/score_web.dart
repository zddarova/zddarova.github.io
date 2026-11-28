import 'dart:js_interop';

import 'package:web/web.dart' as web;

class ArenaScore {
  final _player = web.HTMLAudioElement()
    ..loop = true
    ..volume = .48;

  void start() => _play('pulse', 0);

  void enterPair({required bool trueMode}) {
    _play(trueMode ? 'trio' : 'duet', _player.currentTime.toDouble());
  }

  void _play(String track, double position) {
    _player.src = 'audio/$track.mp3';
    _player.load();
    _player.currentTime = position;
    _player.play().toDart.catchError((Object _) => null);
  }

  void setMuted(bool muted) => _player.muted = muted;
  void dispose() => _player.pause();
}
