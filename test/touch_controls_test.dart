import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:contact_duel/features/arena/ui/arena_game.dart';
import 'package:contact_duel/features/arena/ui/arena_page.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
  ]) {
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
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump();
      final arena = find.byType(GameWidget<ArenaGame>);
      final before = tester.getRect(arena);
      expect(
        find.text('Jump'),
        size.height > size.width ? findsNothing : findsOneWidget,
      );
      await tester.tap(find.text('Start challenge [S]'));
      await tester.pump();
      expect(tester.getRect(arena), before);
      final duel = tester
          .widget<GameWidget<ArenaGame>>(find.byType(GameWidget<ArenaGame>))
          .game!
          .duel;
      expect(find.text('Space'), findsNothing);
      final jumpPosition = tester.getCenter(find.text('Jump'));
      expect((Offset.zero & size).contains(jumpPosition), isTrue);
      final move = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey(Control.left))),
        pointer: 1,
      );
      final jump = await tester.startGesture(jumpPosition, pointer: 2);
      expect(duel.held, containsAll([Control.left, Control.jump]));
      await move.moveTo(
        tester.getCenter(find.byKey(const ValueKey(Control.right))),
      );
      expect(duel.held, {Control.right, Control.jump});
      await jump.up();
      expect(duel.held, {Control.right});
      await move.cancel();
      expect(duel.held, isEmpty);
      duel.takeHit();
      duel.phase.value = DuelPhase.won;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump();
      expect(tester.getRect(arena), before);
      expect(find.text('True Mode [T]'), findsNothing);
      await tester.tap(find.text('Play again [R]'));
      await tester.pump();
      expect(duel.phase.value, DuelPhase.solo);
      expect(tester.getRect(arena), before);
      duel.phase.value = DuelPhase.won;
      await tester.pump();
      expect(tester.getRect(arena), before);
      await tester.tap(find.text('Play again [R]'), warnIfMissed: false);
      expect(duel.phase.value, DuelPhase.won);
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump();
      final view = Offset.zero & size;
      for (final text in [
        'View prize [P]',
        'Play again [R]',
        'True Mode [T]',
      ]) {
        final label = find.text(text);
        final action = find.ancestor(
          of: label,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        final rect = tester.getRect(action);
        expect(rect.intersect(view), rect);
        expect(action.hitTestable(at: const Alignment(0, .95)), findsOneWidget);
      }
      await tester.tap(find.text('True Mode [T]'));
      expect(duel.trueMode, isTrue);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
