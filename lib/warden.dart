import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

enum DuelPhase { ready, solo, pair, won, lost }

enum Move { rush, plunge, cast }

enum Control { left, right, jump, dash, strike }

const floor = 194.0;
const arenaWidth = 384.0;
const wallWidth = 9.0;
const ledgeLeft = 54.0;
const ledgeRight = arenaWidth - ledgeLeft;
const bossRadius = 10.0;
const rushDistance = ledgeRight - ledgeLeft - 2 * bossRadius;
const bossColors = [0xfff3ac66, 0xffed808d, 0xffac91ea];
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
  Move? formationMove;
  bool overheadVolley = false;
  bool get finished => elapsed >= windup + travel + recovery;
  Move get move =>
      formationMove ?? Move.values[(sequence + id) % Move.values.length];
  bool get visible => delay <= 0 && health > 0 && !finished;
  double get entry =>
      side == 1 ? ledgeLeft + bossRadius : ledgeRight - bossRadius;
  double get castX =>
      side == 1 ? wallWidth + bossRadius : arenaWidth - wallWidth - bossRadius;
  double get windup => switch (move) {
    Move.rush => .54,
    Move.plunge => .62,
    Move.cast => .58,
  };
  double get travel => switch (move) {
    Move.rush => 1.04,
    Move.plunge => .38,
    Move.cast => 1.52,
  };
  double get recovery => move == Move.plunge ? .76 : .68;
  double get flight => ((elapsed - windup) / travel).clamp(0, 1);
  double get x => switch (move) {
    Move.rush => entry + side * flight * rushDistance,
    Move.plunge => target.clamp(
      ledgeLeft + bossRadius,
      ledgeRight - bossRadius,
    ),
    Move.cast => castX,
  };
  double get y => switch (move) {
    Move.plunge => 54 + (floor - bossRadius - 54) * flight,
    Move.cast => floor - (overheadVolley ? 43 : 24),
    Move.rush => floor - bossRadius,
  };
  Rect get body => Rect.fromCenter(
    center: Offset(x, y),
    width: bossRadius * 2,
    height: bossRadius * 2,
  );
  Rect? get projectile {
    if (move != Move.cast || elapsed < windup || flight >= 1) return null;
    final swing = math.sin(flight * math.pi);
    return Rect.fromCenter(
      center: Offset(
        castX +
            side *
                swing *
                (arenaWidth - 2 * (wallWidth + bossRadius)) *
                (overheadVolley ? .5 : .84),
        overheadVolley
            ? floor - 21 - 20 * swing
            : floor - 20 - 26 * math.sin(flight * 2 * math.pi),
      ),
      width: 9,
      height: 9,
    );
  }

  void advance(double dt, double playerX) {
    if (formationMove != null) {
      if (elapsed < 0 && elapsed + dt >= 0) target = playerX;
      elapsed += dt;
      return;
    }
    if (delay > 0) {
      delay -= dt;
      if (delay <= 0) target = playerX;
      return;
    }
    elapsed += dt;
    if (elapsed >= windup + travel + recovery) {
      elapsed = 0;
      delay = .25;
      side *= -1;
      sequence++;
    }
  }
}

class Warden extends FlameGame {
  int formation = 0;
  // Both partners finish the phrase before either can start another one.
  void cueFormation() {
    final pattern = formation % 4;
    for (var i = 0; i < bosses.length; i++) {
      final b = bosses[i];
      b.side = (i + formation).isEven ? 1 : -1;
      b.target = x;
      b.overheadVolley = pattern == 0;
      b.formationMove = switch (pattern) {
        0 || 3 => Move.cast,
        1 => i == 0 ? Move.plunge : Move.rush,
        _ => Move.rush,
      };
      final offset = pattern == 1 && i == 1 ? .68 : 0.0;
      b.elapsed = -.28 - offset;
    }
    formation++;
  }

  final phase = ValueNotifier(DuelPhase.ready);
  final status = ValueNotifier('');
  final bosses = <Sentinel>[];
  final held = <Control>{};
  double x = 192, y = floor, vy = 0, facing = 1;
  double dashTime = 0, dashCooldown = 0, strikeTime = 0, strikeCooldown = 0;
  double immunity = 0, jumpHold = 0, remainder = 0;
  int lives = 5, swing = 0;
  bool airDash = true;
  bool airJump = true;
  int wingStep = -1;
  double swingFacing = 1;
  bool get playing =>
      phase.value == DuelPhase.solo || phase.value == DuelPhase.pair;
  bool get grounded => y >= floor;
  Rect get player => Rect.fromLTWH(x - 7, y - 16, 14, 16);
  Rect get blade =>
      Rect.fromLTWH(swingFacing > 0 ? x + 4 : x - 31, y - 18, 27, 21);

  void report() {
    status.value =
        'Health $lives/5    ·    Sentinel health ${bosses.map((b) => b.health).join(" + ")}';
  }

  void start() {
    held.clear();
    formation = 0;
    x = 192;
    y = floor;
    vy = 0;
    facing = 1;
    dashTime = dashCooldown = strikeTime = strikeCooldown = 0;
    immunity = jumpHold = remainder = 0;
    lives = 5;
    swing = 0;
    airDash = airJump = true;
    wingStep = -1;
    bosses
      ..clear()
      ..add(Sentinel(0, 1, .65, 4));
    phase.value = DuelPhase.solo;
    report();
  }

  void input(Control key, bool down) {
    if (!down) {
      held.remove(key);
      if (key == Control.jump && vy < 0 && wingStep < 0) {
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
    } else if (key == Control.jump && !grounded && airJump && dashTime <= 0) {
      airJump = false;
      wingStep = 0;
      jumpHold = 0;
    }
    if (key == Control.dash && dashCooldown <= 0 && (grounded || airDash)) {
      wingStep = -1;
      dashTime = .25;
      dashCooldown = .6;
      jumpHold = 0;
      vy = 0;
      if (!grounded) airDash = false;
    }
    if (key == Control.strike && strikeCooldown <= 0) {
      swingFacing = facing;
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

  void takeHit() {
    lives--;
    immunity = 1.15;
    if (lives == 0) phase.value = DuelPhase.lost;
    report();
  }

  void step() {
    final dir =
        (held.contains(Control.right) ? 1 : 0) -
        (held.contains(Control.left) ? 1 : 0);
    if (dashTime <= 0 && dir != 0) facing = dir.toDouble();
    x = (x + (dashTime > 0 ? facing * dashSpeed : dir * runSpeed) * tick).clamp(
      wallWidth + 7,
      arenaWidth - wallWidth - 7,
    );
    if (dashTime <= 0) {
      if (jumpHold > 0 && jumpHold <= tick && !held.contains(Control.jump)) {
        vy = math.max(vy, -3 * pixelsPerUnit);
      }
      // Monarch Wings applies 1.1 times the jump velocity on steps 4 through 9.
      if (wingStep >= 4) vy = -jumpSpeed * 1.1;
      if (wingStep >= 0 && ++wingStep > 9) wingStep = -1;
      if (jumpHold <= 0) vy = math.min(terminalSpeed, vy + gravity * tick);
      y = math.min(floor, y + vy * tick);
      if (grounded) {
        vy = 0;
        airDash = airJump = true;
        wingStep = -1;
      }
    }
    if (grounded && (x < ledgeLeft || x > ledgeRight)) {
      x = x < ledgeLeft ? ledgeLeft + 30 : ledgeRight - 30;
      dashTime = 0;
      if (immunity <= 0) takeHit();
      if (!playing) return;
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
          ((b.elapsed >= b.windup && player.overlaps(b.body)) ||
              (b.projectile?.overlaps(player) ?? false))) {
        takeHit();
        if (!playing) return;
      }
    }
    if (bosses.every((b) => b.health == 0)) {
      if (phase.value == DuelPhase.solo) {
        bosses
          ..clear()
          ..addAll([Sentinel(1, -1, 0, 3), Sentinel(2, 1, 0, 3)]);
        cueFormation();
        phase.value = DuelPhase.pair;
        report();
      } else {
        phase.value = DuelPhase.won;
      }
    }
    if (phase.value == DuelPhase.pair) {
      final living = bosses.where((b) => b.health > 0);
      if (living.length == 1) {
        final survivor = living.first;
        if (survivor.formationMove != null && survivor.finished) {
          survivor.formationMove = null;
          survivor.overheadVolley = false;
          survivor.elapsed = 0;
          survivor.delay = .45;
        }
      } else if (living.every((b) => b.finished)) {
        cueFormation();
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
    final backdrop = const Rect.fromLTWH(0, 0, arenaWidth, 216);
    canvas.clipRect(backdrop);
    canvas.drawRect(
      backdrop,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, 0),
          const Offset(250, 210),
          const [Color(0xff454c40), Color(0xff262d28), Color(0xff101613)],
          const [0, .56, 1],
        ),
    );
    void line(Offset a, Offset b, int color, double width) {
      canvas.drawLine(
        a,
        b,
        paint
          ..color = Color(color)
          ..strokeWidth = width,
      );
    }

    // Backlit clerestory behind the steel gantries.
    for (var i = 0; i < 8; i++) {
      final left = i * 54.0 - 20;
      box(Rect.fromLTWH(left, 18, 42, 48), 0xff41493c);
      line(Offset(left, 18), Offset(left + 42, 66), 0xff262e28, 2);
      box(Rect.fromLTWH(left + 4, 20, 33, 1.5), 0xffa59865);
      line(Offset(left, 69), Offset(left - 18, 159), 0xff242b24, 5);
    }
    for (var i = 0; i < 10; i++) {
      final x = i * 48.0;
      line(Offset(x, 0), Offset(x + 48, 18), 0xff171f1b, 2);
      line(Offset(x + 48, 18), Offset(x + 48, 0), 0xff171f1b, 3);
    }
    box(const Rect.fromLTWH(0, 14, 384, 4), 0xff1a211d);
    box(const Rect.fromLTWH(0, 69, 384, 3), 0xff262e28);
    for (final origin in [48.0, 156.0, 264.0]) {
      final light = Path()
        ..moveTo(origin, 25)
        ..lineTo(origin + 21, 25)
        ..lineTo(origin + 108, floor)
        ..lineTo(origin + 54, floor)
        ..close();
      canvas.drawPath(light, paint..color = const Color(0x0dd9cb93));
    }
    for (final left in [16.0, 348.0]) {
      box(Rect.fromLTWH(left, 82, 18, 101), 0xff171e1a);
      for (var i = 0; i < 7; i++) {
        box(Rect.fromLTWH(left + 3, 88 + i * 9, 12, 2), 0xff343c32);
      }
    }
    // The inner face meets the side of a sentinel in its wall-cast pose.
    for (final edge in [wallWidth, arenaWidth - wallWidth]) {
      final inward = edge == wallWidth ? 1 : -1;
      final outer = edge - inward * wallWidth;
      box(
        Rect.fromLTRB(
          math.min(outer, edge),
          17,
          math.max(outer, edge),
          floor - 14,
        ),
        0xff333c34,
      );
      line(Offset(edge, 17), Offset(edge, floor - 14), 0xffa79e7a, 1.3);
      for (double h = 32; h < floor - 18; h += 16) {
        line(Offset(outer, h - 3), Offset(edge, h), 0xff777d67, 1.5);
      }
    }
    void eyes(double cx, double cy, int direction, double radius) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(direction * radius / 19, radius / 19);
      box(const Rect.fromLTWH(-3, -5, 6, 6), 0xff183431);
      box(const Rect.fromLTWH(8, -8, 8, 10), 0xff183431);
      box(const Rect.fromLTWH(1, -4, 2, 3), 0xfffff1b7);
      box(const Rect.fromLTWH(13, -6, 3, 5), 0xfffff1b7);
      canvas.restore();
    }

    // The two waiting opponents can be seen before they enter the arena.
    for (var i = 0; i < 3; i++) {
      final seatX = arenaWidth / 2 + (i - 1) * 42;
      box(Rect.fromLTWH(seatX - 12, 58, 24, 4), 0xff45535a);
      if (phase.value == DuelPhase.ready ||
          (phase.value == DuelPhase.solo && i > 0)) {
        box(
          Rect.fromLTWH(seatX - 7, 44, 14, 14),
          Color.lerp(
            const Color(0xff101c25),
            Color(bossColors[i]),
            .6,
          )!.toARGB32(),
        );
        eyes(seatX, 51, seatX > x ? -1 : 1, 7);
      }
    }
    // Empty fourth perch: the snapped outer section hangs below the intact row.
    final brokenX = arenaWidth / 2 + 2 * 42;
    box(Rect.fromLTWH(brokenX - 12, 58, 9, 4), 0xff45535a);
    line(Offset(brokenX - 4, 60), Offset(brokenX + 1, 65), 0xff91876d, 1.2);
    canvas.save();
    canvas.translate(brokenX + 1, 64);
    canvas.rotate(.43);
    box(const Rect.fromLTWH(0, 0, 12, 4), 0xff45535a);
    canvas.restore();
    for (final start in [wallWidth, ledgeRight]) {
      for (double i = 0; i < ledgeLeft - wallWidth; i += 9) {
        final spike = Path()
          ..moveTo(start + i, floor + 12)
          ..lineTo(start + i + 4.5, floor)
          ..lineTo(start + i + 9, floor + 12)
          ..close();
        canvas.drawPath(spike, paint..color = const Color(0xffc89183));
      }
    }
    box(const Rect.fromLTRB(ledgeLeft, floor, ledgeRight, 216), 0xff333930);
    box(
      const Rect.fromLTRB(ledgeLeft, floor, ledgeRight, floor + 2),
      0xffc4ac76,
    );
    for (double i = ledgeLeft + 10; i < ledgeRight - 5; i += 22) {
      line(Offset(i, floor + 7), Offset(i - 7, floor + 15), 0xff555b48, 2);
    }
    for (final b in bosses.where((b) => b.visible)) {
      final color = bossColors[b.id];
      if (b.elapsed < b.windup) {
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
      final direction = b.move == Move.plunge ? (x < b.x ? -1 : 1) : b.side;
      eyes(b.x, b.y, direction, bossRadius);
      final shot = b.projectile;
      if (shot != null) box(shot, color);
    }
    if (immunity <= 0 || (immunity * 12).floor().isEven) {
      box(player, 0xffa4eddf);
      eyes(x, player.center.dy, facing.toInt(), 7);
    }
    if (strikeTime > 0) {
      final progress = (1 - strikeTime / .17).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(x, y - 8);
      canvas.scale(swingFacing, 1);
      canvas.rotate(-.6 + progress * 1.2);
      final slash = Path()
        ..moveTo(6, -17)
        ..quadraticBezierTo(45, -6, 10, 18)
        ..quadraticBezierTo(32, -2, 6, -17)
        ..close();
      canvas.drawPath(
        slash,
        Paint()
          ..color = const Color(0xffffe9b0)
              .withValues(alpha: 1 - progress * .6),
      );
      canvas.restore();
    }
    canvas.restore();
  }
}
