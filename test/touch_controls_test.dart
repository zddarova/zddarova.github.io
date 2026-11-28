import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:contact_duel/features/arena/ui/arena_game.dart';
import 'package:contact_duel/features/arena/ui/arena_page.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('Two-thumb play in a ${size.width} × ${size.height} viewport', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: ArenaPage())),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Start challenge'));
      await tester.pump();
      final duel = tester
          .widget<GameWidget<ArenaGame>>(find.byType(GameWidget<ArenaGame>))
          .game!
          .duel;
      expect(find.text('Space'), findsNothing);
      final jumpPosition = tester.getCenter(find.text('Jump'));
      expect((Offset.zero & size).contains(jumpPosition), isTrue);
      final move = await tester.startGesture(
        tester.getCenter(find.text('←')),
        pointer: 1,
      );
      final jump = await tester.startGesture(jumpPosition, pointer: 2);
      expect(duel.held, containsAll([Control.left, Control.jump]));
      await move.moveTo(tester.getCenter(find.text('→')));
      expect(duel.held, {Control.right, Control.jump});
      await jump.up();
      expect(duel.held, {Control.right});
      await move.cancel();
      expect(duel.held, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
