import 'dart:math' as math;
import 'dart:ui';

import 'package:contact_duel/features/arena/logic/arena_rules.dart';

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
