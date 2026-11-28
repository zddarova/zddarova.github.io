import 'package:contact_duel/features/arena/logic/sentinel.dart';
import 'package:contact_duel/features/arena/logic/duel.dart';
import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('one impact per enemy and swing, including the finishing hit', () {
    var hits = 0;
    final game = Duel(onEnemyHit: () => hits++)..start();
    final enemy = game.bosses.single..delay = 0;
    game.input(Control.strike, true);
    game.step();
    expect(hits, 0);
    game.x = enemy.x - 4;
    game.step();
    game.step();
    expect(hits, 1);
    expect(game.impacts.single.sentinelId, enemy.id);
    for (var i = 0; i < 30; i++) {
      game.update(tick);
    }
    expect(game.impacts, isEmpty);
    game.input(Control.strike, false);
    enemy.health = 1;
    game.input(Control.strike, true);
    game.step();
    expect(game.phase.value, DuelPhase.pair);
    expect(hits, 2);
    expect(game.impacts.single.sentinelId, enemy.id);
  });
  test('damage and final blows have distinct feedback', () {
    final events = <String>[];
    final game = Duel(
      onPlayerHit: () => events.add('hurt'),
      onEnemyHit: () => events.add('hit'),
    )..start();
    game.phase.addListener(() => events.add(game.phase.value.name));
    game.health.value = 2;
    game.x = ledgeLeft - 1;
    game.step();
    game.x = ledgeLeft - 1;
    game.step();
    expect(events, ['hurt']);
    game.immunity = 0;
    game.x = ledgeLeft - 1;
    game.step();
    expect(events, ['hurt', 'lost']);

    game.start();
    game.bosses.single.health = 0;
    game.step();
    for (final enemy in game.bosses) {
      enemy.health = 0;
    }
    final last = game.bosses.first
      ..health = 1
      ..formationMove = Move.rush
      ..elapsed = 0
      ..side = 1;
    game.x = last.x - 4;
    events.clear();
    game.input(Control.strike, true);
    game.step();
    expect(events, ['won']);
  });

  for (final trueMode in [false, true]) {
    test('sentinels return to their own thrones (True Mode: $trueMode)', () {
      final duel = Duel();
      List<ThroneOccupant> seats() => List.generate(3, duel.occupantOf);
      const waiting = ThroneOccupant.waiting,
          fighting = ThroneOccupant.fighting,
          defeated = ThroneOccupant.defeated;
      expect(seats(), [waiting, waiting, waiting]);
      duel.start(trueMode: trueMode);
      expect(seats(), [fighting, waiting, waiting]);
      duel.bosses.single.health = 0;
      duel.step();
      expect(seats(), [trueMode ? fighting : defeated, fighting, fighting]);
      duel.bosses.firstWhere((b) => b.id == 2).health = 0;
      duel.step();
      expect(seats(), [trueMode ? fighting : defeated, fighting, defeated]);
      for (final boss in duel.bosses) {
        boss.health = 0;
      }
      duel.step();
      expect(seats(), [defeated, defeated, defeated]);
      duel.start();
      expect(seats(), [fighting, waiting, waiting]);
    });
  }

  test('one airborne jump, delayed wings impulse and landing recharge', () {
    final g = Duel()
      ..start()
      ..input(Control.jump, true);
    for (int i = 0; i < 8; i++) {
      g.step();
    }
    g.input(Control.jump, false);
    g.input(Control.jump, true);
    expect(g.airJump, false);
    for (int i = 0; i < 4; i++) {
      g.step();
    }
    expect(g.vy, greaterThan(-jumpSpeed));
    g.step();
    expect(g.vy, closeTo(-jumpSpeed * 1.1 + gravity * tick, .001));
    g.input(Control.jump, false);
    g.input(Control.jump, true);
    expect(g.wingStep, 5);
    for (int i = 0; i < 100; i++) {
      g.step();
    }
    expect(g.grounded, true);
    expect(g.airJump, true);
  });
  test('held jump rises higher and dash only recharges on landing in air', () {
    final full = Duel()
      ..start()
      ..input(Control.jump, true);
    final short = Duel()
      ..start()
      ..input(Control.jump, true)
      ..input(Control.jump, false);
    for (var i = 0; i < 25; i++) {
      full.step();
      short.step();
    }
    expect(full.y, lessThan(short.y));
    full.input(Control.dash, true);
    expect(full.airDash, isFalse);
    for (var i = 0; i < 160; i++) {
      full.step();
    }
    expect(full.grounded, isTrue);
    expect(full.airDash, isTrue);
  });
  test(
    'both spike pits catch a ground dash and return the player to safety',
    () {
      for (final side in [-1.0, 1.0]) {
        final g = Duel()..start();
        g.x = side < 0 ? ledgeLeft + 1 : ledgeRight - 1;
        g.facing = side;
        g.input(Control.dash, true);
        g.step();
        expect(g.lives, 4);
        expect(g.x, inInclusiveRange(ledgeLeft, ledgeRight));
        expect(g.dashTime, lessThanOrEqualTo(0));
      }
    },
  );
  test(
    'pair waits for the partner and launches mirrored volleys on one tick',
    () {
      final game = Duel()..start();
      game.bosses.single.health = 0;
      game.step();
      final a = game.bosses.first, b = game.bosses.last;
      expect([a.move, b.move], [Move.cast, Move.cast]);
      for (var i = 0; i < 52; i++) {
        game.step();
      }
      expect(a.projectile, isNotNull);
      expect(
        a.projectile!.center.dx + b.projectile!.center.dx,
        closeTo(arenaWidth, .01),
      );
      expect(a.projectile!.center.dy, b.projectile!.center.dy);
      for (var i = 0; i < 250 && game.formation == 1; i++) {
        game.step();
      }
      expect([a.move, b.move], [Move.plunge, Move.rush]);
      expect(a.elapsed - b.elapsed, closeTo(.68, .001));
      for (var i = 0; i < 250 && !a.finished; i++) {
        game.step();
      }
      expect(a.finished, isTrue);
      expect(game.formation, 2);
      expect(b.finished, isFalse);
      for (var i = 0; i < 250 && game.formation == 2; i++) {
        game.step();
      }
      expect([a.move, b.move], [Move.rush, Move.rush]);
      expect(a.elapsed, b.elapsed);
    },
  );
  test('contact opens after defeating solo and both members of pair', () {
    final g = Duel()..start();
    void finishBoss(Sentinel b) {
      b.delay = 0;
      b.elapsed = .1;
      b.target = g.x + 15;
      b.sequence = (Move.plunge.index - b.id) % 3;
      g.y = b.y + 8;
      g.x = b.x - 15;
      g.vy = 0;
      b.health = 1;
      g.strikeCooldown = 0;
      g.input(Control.strike, false);
      g.input(Control.strike, true);
      g.step();
    }

    finishBoss(g.bosses.single);
    expect(g.phase.value, DuelPhase.pair);
    expect(g.bosses.every((b) => b.visible), isTrue);
    finishBoss(g.bosses.first);
    expect(g.phase.value, DuelPhase.pair);
    finishBoss(g.bosses.last);
    expect(g.phase.value, DuelPhase.won);
  });
}
