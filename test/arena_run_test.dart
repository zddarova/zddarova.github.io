import 'package:contact_duel/features/arena/logic/duel.dart';
import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('arena can be cleared through movement and sword inputs', () {
    final game = Duel()..start();
    for (var frame = 0; frame < 6000 && game.playing; frame++) {
      final enemies = game.bosses.where((b) => b.visible).toList()
        ..sort((a, b) => (a.x - game.x).abs().compareTo((b.x - game.x).abs()));
      final target = enemies.firstOrNull;
      final distance = target == null ? 0.0 : target.x - game.x;
      game.input(Control.left, distance < -26 && game.x > ledgeLeft + 4);
      game.input(Control.right, distance > 26 && game.x < ledgeRight - 4);
      game.input(Control.strike, frame.isEven && distance.abs() < 38);
      final danger = enemies.any(
        (b) =>
            b.move == Move.rush && b.elapsed > .42 && (b.x - game.x).abs() < 80,
      );
      game.input(Control.jump, danger);
      game.input(
        Control.dash,
        target != null && distance.abs() > 120 && game.facing == distance.sign,
      );
      game.update(tick);
    }
    expect(game.phase.value, DuelPhase.won);
  });
}
