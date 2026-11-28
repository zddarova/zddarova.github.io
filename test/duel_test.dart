import 'package:contact_duel/warden.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('held jump rises higher and dash only recharges on landing in air', () {
    final full = Warden()
      ..start()
      ..input(Control.jump, true);
    final short = Warden()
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
        final g = Warden()..start();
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
  test('contact opens after defeating solo and both members of pair', () {
    final g = Warden()..start();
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
