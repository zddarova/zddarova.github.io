import 'package:contact_duel/main.dart';
import 'package:contact_duel/warden.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  testWidgets('victory opens the contact page inside the app', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CardPage()));
    expect(find.textContaining('TAKE THE CHALLENGE'), findsOneWidget);
    expect(find.text('LinkedIn'), findsNothing);
    await tester.ensureVisible(find.textContaining('TAKE THE CHALLENGE'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump();
    final widget = tester.widget<GameWidget<Warden>>(
      find.byType(GameWidget<Warden>),
    );
    expect(widget.game!.phase.value, DuelPhase.ready);
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump();
    expect(widget.game!.phase.value, DuelPhase.solo);
    expect(find.byIcon(Icons.favorite), findsNWidgets(5));
    widget.game!.takeHit();
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsNWidgets(4));
    widget.game!.phase.value = DuelPhase.lost;
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(widget.game!.phase.value, DuelPhase.lost);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(widget.game!.phase.value, DuelPhase.solo);
    widget.game!.phase.value = DuelPhase.won;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Challenge passed'), findsOneWidget);
    expect(find.text('View the prize'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(find.text('Contact details'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('View the prize'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Contact details'), findsOneWidget);
    expect(find.textContaining('Andrii K'), findsOneWidget);
    expect(
      find.textContaining('Lead Product Engineer (Mobile & Backend)'),
      findsOneWidget,
    );
    expect(find.text('LinkedIn'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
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
    expect(widget.game!.phase.value, DuelPhase.solo);
    expect(widget.game!.lives, 5);
    widget.game!.phase.value = DuelPhase.won;
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Play again (R)'));
    await tester.pump();
    expect(widget.game!.phase.value, DuelPhase.solo);
    await tester.pumpWidget(const SizedBox());
  });
}
