import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contact_duel/features/arena/ui/arena_page.dart';
import 'package:contact_duel/features/arena/music_controller.dart';
import 'package:contact_duel/features/contacts/ui/contacts_page.dart';
import 'package:contact_duel/features/arena/ui/arena_game.dart';
import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  testWidgets('Saved mute and regular victory survive a fresh session', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'musicMuted': true,
      'prizeUnlocked': true,
    });
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ArenaPage())),
    );
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    expect(find.text('True Mode [T]'), findsNothing);
    await tester.tap(find.text('View prize [P]'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final enable = find.byTooltip('Enable music [M]');
    expect(enable, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump();
    expect(
      (await SharedPreferences.getInstance()).getBool('musicMuted'),
      false,
    );
    await tester.pumpWidget(const SizedBox());
    final fresh = ProviderContainer();
    addTearDown(fresh.dispose);
    fresh.read(musicMutedProvider);
    await tester.pump();
    expect(fresh.read(musicMutedProvider), false);
  });

  testWidgets(
    'Exit keys and close button abandon a fight without granting a prize',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: ArenaPage())),
      );
      final duel = tester
          .widget<GameWidget<ArenaGame>>(find.byType(GameWidget<ArenaGame>))
          .game!
          .duel;
      for (final key in [
        LogicalKeyboardKey.escape,
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.numpadEnter,
        null,
      ]) {
        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
        await tester.pump();
        expect(duel.phase.value, DuelPhase.solo);
        if (key == LogicalKeyboardKey.enter) {
          duel.bosses.single.health = 0;
          duel.step();
          await tester.pump();
          expect(duel.phase.value, DuelPhase.pair);
        }
        if (key == null) {
          await tester.tap(find.byIcon(Icons.close));
        } else {
          await tester.sendKeyEvent(key);
        }
        await tester.pump();
        expect(duel.phase.value, DuelPhase.ready);
        expect(duel.bosses, isEmpty);
        expect(find.byIcon(Icons.close), findsNothing);
        expect(find.text('View prize [P]'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('victory opens the contact page inside the app', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ArenaPage())),
    );
    expect(find.textContaining('TAKE THE CHALLENGE'), findsOneWidget);
    final secretHint = find.text(
      'Win without taking damage to unlock a secret.',
    );
    expect(secretHint, findsOneWidget);
    expect(find.text('View prize [P]'), findsNothing);
    expect(find.text('LinkedIn [L]'), findsNothing);
    await tester.ensureVisible(find.textContaining('TAKE THE CHALLENGE'));
    await tester.pump();
    final introButton = find.text('Start challenge [S]');
    final introPosition = tester.getCenter(introButton);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getCenter(introButton), introPosition);
    await tester.tap(introButton, warnIfMissed: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.pump();
    final widget = tester.widget<GameWidget<ArenaGame>>(
      find.byType(GameWidget<ArenaGame>),
    );
    expect(widget.game!.duel.phase.value, DuelPhase.ready);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(widget.game!.duel.phase.value, DuelPhase.ready);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.pump();
    expect(widget.game!.duel.phase.value, DuelPhase.solo);
    expect(find.byIcon(Icons.favorite), findsNWidgets(5));
    widget.game!.duel.takeHit();
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsNWidgets(4));
    widget.game!.duel.phase.value = DuelPhase.won;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    expect(find.text('True Mode [T]'), findsNothing);
    expect(secretHint, findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool('trueModeUnlocked'),
      isNot(true),
    );
    expect(
      (await SharedPreferences.getInstance()).getBool('prizeUnlocked'),
      true,
    );
    expect(find.text('True Mode unlocked'), findsNothing);
    await tester.tap(find.text('Play again [R]'));
    await tester.pump();
    widget.game!.duel.phase.value = DuelPhase.lost;
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(widget.game!.duel.phase.value, DuelPhase.lost);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    await tester.tap(find.text('Try again [R]'));
    await tester.pump();
    expect(widget.game!.duel.phase.value, DuelPhase.solo);
    widget.game!.duel.phase.value = DuelPhase.won;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Challenge passed'), findsOneWidget);
    expect(find.text('True Mode unlocked'), findsOneWidget);
    expect(secretHint, findsNothing);
    expect(find.text('View prize [P]'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(find.text('Contact details'), findsNothing);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.pump();
    final prize = find.text('View prize [P]');
    final replayButton = find.text('Play again [R]');
    final trueButton = find.text('True Mode [T]');
    expect(
      tester.getCenter(prize).dy,
      lessThan(tester.getCenter(replayButton).dy),
    );
    expect(
      tester.getCenter(replayButton).dy,
      lessThan(tester.getCenter(trueButton).dy),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ContactsPage), findsOneWidget);
    expect(find.text('Contact details'), findsNothing);
    final back = tester.getCenter(find.byType(BackButton));
    final music = tester.getCenter(
      find.descendant(
        of: find.byType(ContactsPage),
        matching: find.byTooltip('Mute music [M]'),
      ),
    );
    final avatar = tester.getRect(find.byType(CircleAvatar));
    expect(music.dy, closeTo(back.dy, 1));
    expect(avatar.top - back.dy, inInclusiveRange(0, 75));
    expect(music.dx - back.dx, lessThan(480));
    expect(find.textContaining('Andrii K'), findsOneWidget);
    expect(
      find.textContaining('Product Engineer\nMobile and Backend'),
      findsOneWidget,
    );
    expect(find.text('LinkedIn [L]'), findsOneWidget);
    expect(find.text('GitHub [G]'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ContactsPage),
        matching: find.byType(CircleAvatar),
      ),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(widget.game!.duel.phase.value, DuelPhase.solo);
    expect(widget.game!.duel.lives, 5);
    widget.game!.duel.phase.value = DuelPhase.won;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    expect(find.text('True Mode unlocked'), findsNothing);
    await tester.tap(find.text('Play again [R]'));
    await tester.pump();
    expect(widget.game!.duel.phase.value, DuelPhase.solo);
    expect(
      (await SharedPreferences.getInstance()).getBool('trueModeUnlocked'),
      true,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ArenaPage())),
    );
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('True Mode [T]'), findsOneWidget);
    expect(find.text('View prize [P]'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ContactsPage), findsOneWidget);
    await tester.tap(find.byTooltip('Mute music [M]'));
    await tester.pump();
    expect((await SharedPreferences.getInstance()).getBool('musicMuted'), true);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
    final replay = tester
        .widget<GameWidget<ArenaGame>>(find.byType(GameWidget<ArenaGame>))
        .game!
        .duel;
    expect(replay.trueMode, true);
    expect(replay.bosses.length, 1);
    replay.bosses.single.health = 0;
    replay.step();
    expect(replay.bosses.map((b) => b.id).toSet(), {0, 1, 2});
    expect(replay.bosses.map((b) => b.move), [
      Move.cast,
      Move.cast,
      Move.plunge,
    ]);
    await tester.pumpWidget(const SizedBox());
  });
}
