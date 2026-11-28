import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

enum DuelPhase { ready, playing, won, lost }

class Warden extends FlameGame {
  final phase = ValueNotifier(DuelPhase.ready);
  final status = ValueNotifier('');
  int armour = 4;
  int lives = 3;
  double beat = 0;
  double clock = 0;
  double get period => 1.9 - (4 - armour) * .15;

  void start() {
    armour = 4;
    lives = 3;
    beat = 0;
    phase.value = DuelPhase.playing;
    report('Приготовься');
  }

  void report(String message) {
    status.value = '$message   ·   Броня $armour   ·   Жизни $lives';
  }

  void miss(String message) {
    beat = 0;
    lives--;
    if (lives == 0) phase.value = DuelPhase.lost;
    report(message);
  }

  void parry() {
    if (phase.value != DuelPhase.playing) return;
    if ((beat - .75).abs() > .11) {
      miss(beat < .75 ? 'Рано' : 'Поздно');
      return;
    }
    armour--;
    beat = 0;
    if (armour == 0) phase.value = DuelPhase.won;
    report('Парировано');
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = math.min(dt, .06);
    clock += step;
    if (phase.value != DuelPhase.playing) return;
    beat += step / period;
    if (beat >= 1) miss('Пропущен удар');
  }

  @override
  Color backgroundColor() => const Color(0xff111d26);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final center = Offset(size.x / 2, size.y / 2);
    final unit = math.min(size.x, size.y) / 2.25;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(unit);
    final pen = Paint()..style = PaintingStyle.stroke;
    void ring(double radius, Color color, double width) {
      pen.color = color;
      pen.strokeWidth = width;
      canvas.drawCircle(Offset.zero, radius, pen);
    }

    const brass = Color(0xffe7b675);
    const steel = Color(0xff639091);
    for (var i = 0; i < 48; i++) {
      final angle = i * math.pi / 24;
      final axis = Offset(math.cos(angle), math.sin(angle));
      pen.color = steel;
      pen.strokeWidth = .008;
      canvas.drawLine(axis * .94, axis * (i % 4 == 0 ? .99 : .96), pen);
    }
    ring(.42, brass, .021);
    if (phase.value == DuelPhase.playing) {
      ring(.96 - .72 * beat, const Color(0xffa9f1e1), .035);
    }
    canvas.rotate(math.sin(clock * 1.7) * .12);
    final shell = Path()
      ..moveTo(0, -.33)
      ..lineTo(.2, -.09)
      ..lineTo(.16, .16)
      ..lineTo(0, .29)
      ..lineTo(-.16, .16)
      ..lineTo(-.2, -.09)
      ..close();
    canvas.drawPath(shell, Paint()..color = const Color(0xff314952));
    pen.color = brass;
    pen.strokeWidth = .014;
    canvas.drawPath(shell, pen);
    canvas.drawLine(const Offset(-.13, -.04), const Offset(.13, -.04), pen);
    canvas.drawCircle(const Offset(0, -.04), .034, Paint()..color = brass);
    canvas.restore();
  }
}
