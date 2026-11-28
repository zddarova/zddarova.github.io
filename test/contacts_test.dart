import 'package:contact_duel/main.dart';
import 'package:contact_duel/warden.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('victory opens the contact page inside the app', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CardPage()));
    expect(find.text('Start challenge'), findsOneWidget);
    expect(find.text('LinkedIn'), findsNothing);
    await tester.ensureVisible(find.text('Start challenge'));
    await tester.tap(find.text('Start challenge'));
    await tester.pump();
    final widget = tester.widget<GameWidget<Warden>>(
      find.byType(GameWidget<Warden>),
    );
    expect(widget.game!.phase.value, DuelPhase.solo);
    widget.game!.phase.value = DuelPhase.won;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Contact details'), findsOneWidget);
    expect(find.text('LinkedIn'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
    expect(find.byType(CircleAvatar), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
