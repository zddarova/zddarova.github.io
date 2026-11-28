import 'package:contact_duel/main.dart' as app;
import 'package:contact_duel/features/arena/ui/arena_game.dart';
import 'package:contact_duel/features/arena/ui/arena_preview.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Preview URLs show fixed phases without changing saved progress',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 620);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      app.main();
      await tester.pump();
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      Rect? baseline;
      for (final preview in ArenaPreview.values) {
        nav.pushReplacementNamed(preview.path);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump();
        final arena = find.byType(GameWidget<ArenaGame>);
        expect(
          tester.widget<GameWidget<ArenaGame>>(arena).game!.duel.phase.value,
          preview.phase,
        );
        baseline ??= tester.getRect(arena);
        expect(tester.getRect(arena), baseline);
        expect(find.byTooltip('Switch preview'), findsOneWidget);
        if (preview == ArenaPreview.win || preview == ArenaPreview.unlock) {
          expect(
            find.text('True Mode [T]'),
            preview == ArenaPreview.unlock ? findsOneWidget : findsNothing,
          );
        }
      }
      expect(
        (await SharedPreferences.getInstance()).getBool('trueModeUnlocked'),
        isNull,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
}
