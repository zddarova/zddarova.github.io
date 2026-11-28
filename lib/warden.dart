import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

enum DuelPhase { ready, solo, pair, won, lost }

enum Move { rush, plunge, cast }

enum Control { left, right, jump, dash, strike }

const floor = 194.0;
const arenaWidth = 384.0;
// One Unity world unit occupies 16 logical pixels in this arena.
const pixelsPerUnit = 16.0;
const runSpeed = 8.3 * pixelsPerUnit;
const jumpSpeed = 16.65 * pixelsPerUnit;
const dashSpeed = 20 * pixelsPerUnit;
const gravity = 60 * .79 * pixelsPerUnit;
const terminalSpeed = 20 * pixelsPerUnit;
const tick = .02;

class Sentinel {
  Sentinel(this.id, this.side, this.delay, this.health);
  final int id;
  int side;
  double delay;
  int health;
  int sequence = 0;
  double elapsed = 0;
  double target = 0;
  int lastHit = -1;
  Move get move => Move.values[(sequence + id) % Move.values.length];
  bool get visible => delay <= 0 && health > 0;
  double get entry => side == 1 ? 18 : arenaWidth - 18;
  double get flight => ((elapsed - .45) / .83).clamp(0, 1);
  double get x => switch (move) {
    Move.rush => entry + side * flight * (arenaWidth - 36),
    Move.plunge => target,
    Move.cast => entry,
  };
  double get y => switch (move) {
    Move.plunge => 30 + (floor - 42) * ((elapsed - .45) / .31).clamp(0, 1),
    Move.cast => floor - 24,
    Move.rush => floor - 12,
  };
  Rect get body => Rect.fromCenter(center: Offset(x, y), width: 24, height: 24);
  Rect? get projectile {
    if (move != Move.cast || elapsed < .45 || flight >= 1) return null;
    final swing = math.sin(flight * math.pi);
    return Rect.fromCenter(
      center: Offset(
        entry + side * swing * 265,
        floor - 20 - 26 * math.sin(flight * 2 * math.pi),
      ),
      width: 9,
      height: 9,
    );
  }

  void advance(double dt, double playerX) {
    if (delay > 0) {
      delay -= dt;
      if (delay <= 0) target = playerX;
      return;
    }
    elapsed += dt;
    if (elapsed >= 1.58) {
      elapsed = 0;
      delay = .25;
      side *= -1;
      sequence++;
    }
  }
}

class Warden extends FlameGame {
  final phase = ValueNotifier(DuelPhase.ready);
  final status = ValueNotifier('');
  final bosses = <Sentinel>[];
  final held = <Control>{};
  double x = 192, y = floor, vy = 0, facing = 1;
  double dashTime = 0, dashCooldown = 0, strikeTime = 0, strikeCooldown = 0;
  double immunity = 0, jumpHold = 0, remainder = 0;
  int lives = 5, swing = 0;
  bool airDash = true;
  bool get playing =>
      phase.value == DuelPhase.solo || phase.value == DuelPhase.pair;
  bool get grounded => y >= floor;
  Rect get player => Rect.fromLTWH(x - 7, y - 16, 14, 16);
  Rect get blade => Rect.fromLTWH(facing > 0 ? x + 4 : x - 31, y - 18, 27, 21);

  void report() {
    status.value =
        'Жизни $lives/5    ·    Броня ${bosses.map((b) => b.health).join(" + ")}';
  }

  void start() {
    held.clear();
    x = 192;
    y = floor;
    vy = 0;
    facing = 1;
    dashTime = dashCooldown = strikeTime = strikeCooldown = 0;
    immunity = jumpHold = remainder = 0;
    lives = 5;
    swing = 0;
    airDash = true;
    bosses
      ..clear()
      ..add(Sentinel(0, 1, .65, 4));
    phase.value = DuelPhase.solo;
    report();
  }

  void input(Control key, bool down) {
    if (!down) {
      held.remove(key);
      if (key == Control.jump && vy < 0) {
        jumpHold = math.max(0, jumpHold - 5 * tick);
        if (jumpHold == 0) vy = math.max(vy, -3 * pixelsPerUnit);
      }
      return;
    }
    if (!playing || !held.add(key)) return;
    if (key == Control.jump && grounded && dashTime <= 0) {
      vy = -jumpSpeed;
      jumpHold = 9 * tick;
      y -= .001;
    }
    if (key == Control.dash && dashCooldown <= 0 && (grounded || airDash)) {
      dashTime = .25;
      dashCooldown = .6;
      jumpHold = 0;
      vy = 0;
      if (!grounded) airDash = false;
    }
    if (key == Control.strike && strikeCooldown <= 0) {
      strikeTime = .17;
      strikeCooldown = .41;
      swing++;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!playing) return;
    remainder += math.min(dt, .1);
    while (remainder >= tick && playing) {
      step();
      remainder -= tick;
    }
  }

  void step() {
    final dir =
        (held.contains(Control.right) ? 1 : 0) -
        (held.contains(Control.left) ? 1 : 0);
    if (dashTime <= 0 && dir != 0) facing = dir.toDouble();
    x = (x + (dashTime > 0 ? facing * dashSpeed : dir * runSpeed) * tick).clamp(
      8,
      arenaWidth - 8,
    );
    if (dashTime <= 0) {
      if (jumpHold > 0 && jumpHold <= tick && !held.contains(Control.jump)) {
        vy = math.max(vy, -3 * pixelsPerUnit);
      }
      if (jumpHold <= 0) vy = math.min(terminalSpeed, vy + gravity * tick);
      y = math.min(floor, y + vy * tick);
      if (grounded) {
        vy = 0;
        airDash = true;
      }
    }
    for (final b in bosses.where((b) => b.health > 0)) {
      b.advance(tick, x);
      if (!b.visible) continue;
      if (strikeTime > 0 && b.lastHit != swing && blade.overlaps(b.body)) {
        b.lastHit = swing;
        b.health--;
        report();
        if (b.health == 0) continue;
      }
      if (immunity <= 0 &&
          ((b.elapsed >= .45 && player.overlaps(b.body)) ||
              (b.projectile?.overlaps(player) ?? false))) {
        lives--;
        immunity = 1.15;
        report();
        if (lives == 0) {
          phase.value = DuelPhase.lost;
          return;
        }
      }
    }
    if (bosses.every((b) => b.health == 0)) {
      if (phase.value == DuelPhase.solo) {
        bosses
          ..clear()
          ..addAll([Sentinel(1, -1, 1, 3), Sentinel(2, 1, 1.75, 3)]);
        phase.value = DuelPhase.pair;
        report();
      } else {
        phase.value = DuelPhase.won;
      }
    }
    immunity -= tick;
    jumpHold -= tick;
    dashTime -= tick;
    dashCooldown -= tick;
    strikeTime -= tick;
    strikeCooldown -= tick;
  }

  @override
  Color backgroundColor() => const Color(0xff101c25);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final scale = math.min(size.x / arenaWidth, size.y / 216);
    canvas.save();
    canvas.translate(
      (size.x - arenaWidth * scale) / 2,
      (size.y - 216 * scale) / 2,
    );
    canvas.scale(scale);
    final paint = Paint();
    void box(Rect bounds, int color) =>
        canvas.drawRect(bounds, paint..color = Color(color));
    for (var i = 0; i < 9; i++) {
      box(Rect.fromLTWH(12 + i * 45, 22, 6, 172), 0xff1c2c35);
      box(Rect.fromLTWH(9 + i * 45, 20, 12, 4), 0xff2d4146);
    }
    box(const Rect.fromLTWH(0, floor, arenaWidth, 22), 0xff354b50);
    box(const Rect.fromLTWH(0, floor, arenaWidth, 2), 0xffb7aa82);
    for (final b in bosses.where((b) => b.visible)) {
      final color = [0xfff3ac66, 0xffed808d, 0xffac91ea][b.id];
      if (b.elapsed < .45) {
        if (b.move == Move.plunge) {
          box(Rect.fromLTWH(b.x - 12, floor - 2, 24, 2), color);
        }
        if (b.move == Move.rush) {
          box(
            Rect.fromLTWH(b.x + (b.side > 0 ? 12 : -26), b.y - 1, 14, 2),
            color,
          );
        }
      }
      box(b.body, color);
      box(Rect.fromLTWH(b.x - 7, b.y - 5, 14, 3), 0xff302d32);
      final shot = b.projectile;
      if (shot != null) box(shot, color);
    }
    if (immunity <= 0 || (immunity * 12).floor().isEven) {
      box(player, 0xffa4eddf);
    }
    if (strikeTime > 0) box(blade, 0xffffe9b0);
    canvas.restore();
  }
}
