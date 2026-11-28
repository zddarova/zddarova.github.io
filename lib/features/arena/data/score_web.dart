import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

class ArenaScore {
  ArenaScore() {
    _subscriptions.addAll([
      web.document.onVisibilityChange.listen((_) => _updateVisibility()),
      for (final event in ['pagehide', 'blur'])
        web.EventStreamProvider<web.Event>(event)
            .forTarget(web.window)
            .listen((_) => _setVisible(false)),
      for (final event in ['pageshow', 'focus'])
        web.EventStreamProvider<web.Event>(event)
            .forTarget(web.window)
            .listen((_) => _updateVisibility()),
    ]);
  }

  final _subscriptions = <StreamSubscription<web.Event>>[];
  final _buffers = <String, Future<web.AudioBuffer>>{};
  final _voices = <({web.AudioBufferSourceNode source, web.GainNode gain})>[];
  web.AudioContext? _context;
  web.GainNode? _master;
  web.GainNode? _visibilityGain;
  Timer? _suspendTimer;
  bool _muted = false;
  bool _visible = !web.document.hidden;
  bool _inPair = false;
  int _generation = 0;

  void _updateVisibility() =>
      _setVisible(!web.document.hidden && web.document.hasFocus());

  void _setVisible(bool visible) {
    _visible = visible;
    final context = _context;
    if (context == null) return;
    _suspendTimer?.cancel();
    final gain = _visibilityGain!.gain;
    final now = context.currentTime;
    final level = gain.value;
    gain.cancelScheduledValues(now);
    gain.setValueAtTime(level, now);
    gain.linearRampToValueAtTime(visible ? 1 : 0, now + .025);
    if (visible) {
      _run(context.resume().toDart);
    } else {
      _suspendTimer = Timer(const Duration(milliseconds: 40), () {
        if (!_visible) _run(context.suspend().toDart);
      });
    }
  }

  void _run(Future<void> operation) {
    unawaited(
      operation.catchError((Object error) => debugPrint('Score: $error')),
    );
  }

  Future<web.AudioBuffer> _load(String name, web.AudioContext context) =>
      _buffers.putIfAbsent(name, () async {
        try {
          final response = await web.window
              .fetch(Uri.base.resolve('audio/$name.wav').toString().toJS)
              .toDart;
          if (!response.ok) {
            throw StateError('Could not load $name: ${response.status}');
          }
          return await context
              .decodeAudioData(await response.arrayBuffer().toDart)
              .toDart;
        } catch (_) {
          _buffers.remove(name);
          rethrow;
        }
      });

  void start({bool trueMode = false}) {
    final context = _context ??= web.AudioContext();
    _visibilityGain ??= context.createGain()..connect(context.destination);
    _master ??= context.createGain()..connect(_visibilityGain!);
    setMuted(_muted);
    _setVisible(_visible);
    _stopVoices();
    _inPair = false;
    _run(_startLoops(context, trueMode, ++_generation));
  }

  Future<void> _startLoops(
    web.AudioContext context,
    bool trueMode,
    int generation,
  ) async {
    final buffers = await Future.wait([
      _load('pulse', context),
      _load(trueMode ? 'trio' : 'duet', context),
    ]);
    if (generation != _generation) return;
    // Both loops start on the same audio frame and share the clock across
    // suspends. Changing phase only changes the two gains.
    final when = context.currentTime + .025;
    for (var index = 0; index < buffers.length; index++) {
      final gain = context.createGain()..connect(_master!);
      gain.gain.value = index == (_inPair ? 1 : 0) ? 1 : 0;
      final source = context.createBufferSource()
        ..buffer = buffers[index]
        ..loop = true
        ..connect(gain)
        ..start(when);
      _voices.add((source: source, gain: gain));
    }
  }

  void enterPair() {
    if (_inPair) return;
    _inPair = true;
    if (_voices.isEmpty) return;
    final now = _context!.currentTime;
    // Linear, complementary gains keep the shared bass at the same level.
    for (var i = 0; i < _voices.length; i++) {
      _voices[i].gain.gain
        ..setValueAtTime(i == 0 ? 1 : 0, now)
        ..linearRampToValueAtTime(i == 0 ? 0 : 1, now + .32);
    }
  }

  void setMuted(bool muted) {
    _muted = muted;
    _master?.gain.value = muted ? 0 : .48;
  }

  void _stopVoices() {
    for (final voice in _voices) {
      voice.source
        ..stop()
        ..disconnect();
      voice.gain.disconnect();
    }
    _voices.clear();
  }

  void stop() {
    _generation++;
    _stopVoices();
  }

  void dispose() {
    _suspendTimer?.cancel();
    stop();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    final context = _context;
    if (context != null) _run(context.close().toDart);
  }
}
