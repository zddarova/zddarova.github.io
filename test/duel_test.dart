import 'package:contact_duel/warden.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a loss can be retried and four timed parries unlock contact', () {
    final game = Warden();
    game.parry();
    expect(game.phase.value, DuelPhase.ready);
    game.start();
    for (var hit = 0; hit < 3; hit++) {
      game.parry();
    }
    expect(game.phase.value, DuelPhase.lost);
    game.start();
    for (var hit = 0; hit < 4; hit++) {
      while (game.beat < .75) {
        game.update(1 / 60);
      }
      game.parry();
    }
    expect(game.phase.value, DuelPhase.won);
    expect(game.lives, 3);
  });
}
