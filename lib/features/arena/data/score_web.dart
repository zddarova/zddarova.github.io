import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

typedef _Voice = ({web.AudioBufferSourceNode source, web.GainNode gain});

class ArenaScore {
  final _context = web.AudioContext();
  late final _output = _context.createGain()..connect(_context.destination);
  final _buffers = <String, Future<web.AudioBuffer>>{};
  final _voices = <_Voice>{};
  int _generation = 0;
  double? _origin;

  Future<web.AudioBuffer> _load(String name) async {
    final response = await web.window.fetch('audio/$name.mp3'.toJS).toDart;
    if (!response.ok) throw StateError('Could not load $name');
    return _context.decodeAudioData(await response.arrayBuffer().toDart).toDart;
  }

  void start() {
    _stop();
    unawaited(_play('pulse', ++_generation));
  }

  void enterPair({required bool trueMode}) {
    unawaited(_play(trueMode ? 'trio' : 'duet', ++_generation));
  }

  Future<void> _play(String name, int generation) async {
    try {
      final resume = _context.resume().toDart;
      final buffer = await _buffers.putIfAbsent(name, () => _load(name));
      await resume;
      if (generation != _generation) return;
      final start = _context.currentTime + .02;
      final source = _context.createBufferSource()
        ..buffer = buffer
        ..loop = true;
      final gain = _context.createGain()..connect(_output);
      source.connect(gain);
      // Both premixes contain the same pulse. Linear ramps preserve its level.
      const fade = .65;
      gain.gain.setValueAtTime(_voices.isEmpty ? 1 : 0, start);
      gain.gain.linearRampToValueAtTime(1, start + fade);
      for (final old in _voices) {
        old.gain.gain.setValueAtTime(1, start);
        old.gain.gain.linearRampToValueAtTime(0, start + fade);
        old.source.stop(start + fade);
      }
      final voice = (source: source, gain: gain);
      _voices.add(voice);
      source.onended = ((web.Event _) {
        _voices.remove(voice);
        source.disconnect();
        gain.disconnect();
      }).toJS;
      _origin ??= start;
      source.start(start, (start - _origin!) % buffer.duration);
    } catch (_) {
      _buffers.remove(name);
    }
  }

  void _stop() {
    for (final voice in _voices) {
      voice.source.stop();
      voice.gain.disconnect();
    }
    _voices.clear();
    _origin = null;
  }

  ArenaScore() {
    setMuted(false);
  }
  void setMuted(bool muted) => _output.gain.value = muted ? 0 : .48;
  void dispose() {
    _generation++;
    _stop();
    _context.close();
  }
}
