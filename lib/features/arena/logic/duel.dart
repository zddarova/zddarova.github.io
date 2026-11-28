import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:contact_duel/features/arena/logic/sentinel.dart';

enum ThroneOccupant { waiting, fighting, defeated }

class HitImpact {
  HitImpact(this.sentinelId, this.position);
  final int sentinelId;
  final Offset position;
  static const duration = .16;
  double age = 0;
}

class Duel {
  Duel({this.onEnemyHit, this.onPlayerHit});
  final VoidCallback? onEnemyHit;
  final VoidCallback? onPlayerHit;
  final impacts = <HitImpact>[];

  ThroneOccupant occupantOf(int id) {
    if (phase.value == DuelPhase.won) return ThroneOccupant.defeated;
    for (final sentinel in bosses) {
      if (sentinel.id == id) {
        return sentinel.health > 0
            ? ThroneOccupant.fighting
            : ThroneOccupant.defeated;
      }
    }
    // The first sentinel leaves the active roster after the normal solo round.
    return id == 0 && bosses.isNotEmpty
        ? ThroneOccupant.defeated
        : ThroneOccupant.waiting;
  }

  int formation = 0;
  bool trueMode = false;
  bool tookDamage = false;
  // Both partners finish the phrase before either can start another one.
  void cueFormation() {
    final pattern = formation % 4;
    final living = bosses.where((b) => b.health > 0).toList();
    for (var i = 0; i < living.length; i++) {
      final b =
          living[(i + (living.length == 3 ? formation : 0)) % living.length];
      if (i == 2) {
        b.side = x < arenaWidth / 2 ? -1 : 1;
        b.target = x;
        b.overheadVolley = false;
        b.formationMove = pattern == 1 ? Move.cast : Move.plunge;
        b.elapsed = -.98;
        continue;
      }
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
  final health = ValueNotifier(5);
  final bosses = <Sentinel>[];
  final held = <Control>{};
  double x = 192, y = floor, vy = 0, facing = 1;
  double dashTime = 0, dashCooldown = 0, strikeTime = 0, strikeCooldown = 0;
  double immunity = 0, jumpHold = 0, remainder = 0;
  int get lives => health.value;
  int swing = 0;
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

  void start({bool trueMode = false}) {
    _resetArena();
    this.trueMode = trueMode;
    bosses.add(Sentinel(0, 1, .65, 4));
    phase.value = DuelPhase.solo;
  }

  void leave() {
    if (!playing) return;
    _resetArena();
    trueMode = false;
    phase.value = DuelPhase.ready;
  }

  void _resetArena() {
    impacts.clear();
    bosses.clear();
    swingFacing = 1;
    tookDamage = false;
    held.clear();
    formation = 0;
    x = 192;
    y = floor;
    vy = 0;
    facing = 1;
    dashTime = dashCooldown = strikeTime = strikeCooldown = 0;
    immunity = jumpHold = remainder = 0;
    health.value = 5;
    swing = 0;
    airDash = airJump = true;
    wingStep = -1;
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

  void update(double dt) {
    for (final impact in impacts) {
      impact.age += dt;
    }
    impacts.removeWhere((impact) => impact.age >= HitImpact.duration);
    if (!playing) return;
    remainder += math.min(dt, .1);
    while (remainder >= tick && playing) {
      step();
      remainder -= tick;
    }
  }

  void takeHit() {
    tookDamage = true;
    health.value--;
    immunity = 1.15;
    if (lives == 0) {
      phase.value = DuelPhase.lost;
    } else {
      onPlayerHit?.call();
    }
  }

  void step() {
    final livesBefore = lives;
    var hitEnemy = false;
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
        impacts.add(HitImpact(b.id, blade.intersect(b.body).center));
        hitEnemy = true;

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
          ..addAll([
            Sentinel(1, -1, 0, 3),
            Sentinel(2, 1, 0, 3),
            if (trueMode) Sentinel(0, 1, 0, 3),
          ]);
        cueFormation();
        phase.value = DuelPhase.pair;
      } else {
        phase.value = DuelPhase.won;
      }
    }
    if (hitEnemy && playing && lives == livesBefore) onEnemyHit?.call();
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
}
