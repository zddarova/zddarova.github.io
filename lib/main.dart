import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'warden.dart';

void main() => runApp(
  MaterialApp(
    title: 'Andrii · Flutter developer',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const CardPage(),
  ),
);

class CardPage extends StatefulWidget {
  const CardPage({super.key});
  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends State<CardPage> {
  final game = Warden();
  final profile = Uri.https('github.com', '/zddarova');

  final arenaFocus = FocusNode();
  static final keys = {
    LogicalKeyboardKey.arrowLeft: Control.left,
    LogicalKeyboardKey.arrowRight: Control.right,
    LogicalKeyboardKey.space: Control.jump,
    LogicalKeyboardKey.keyX: Control.dash,
    LogicalKeyboardKey.keyZ: Control.strike,
  };

  @override
  void dispose() {
    arenaFocus.dispose();
    super.dispose();
  }

  Widget touch(Control control, String label) {
    return Listener(
      onPointerDown: (_) => game.input(control, true),
      onPointerUp: (_) => game.input(control, false),
      onPointerCancel: (_) => game.input(control, false),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        alignment: Alignment.center,
        width: control == Control.left || control == Control.right ? 48 : 76,
        color: const Color(0xff253841),
        child: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff101c25),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Focus(
                focusNode: arenaFocus,
                onFocusChange: (focused) {
                  if (!focused) game.held.clear();
                },
                onKeyEvent: (_, event) {
                  final key = keys[event.logicalKey];
                  if (key == null || !game.playing) {
                    return KeyEventResult.ignored;
                  }
                  if (event is! KeyRepeatEvent) {
                    game.input(key, event is KeyDownEvent);
                  }
                  return KeyEventResult.handled;
                },
                child: ValueListenableBuilder(
                  valueListenable: game.phase,
                  builder: (_, phase, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Andrii',
                          style: TextStyle(fontSize: 40, fontFamily: 'serif'),
                        ),
                        const Text('Flutter-разработчик'),
                        const SizedBox(height: 16),
                        Text(switch (phase) {
                          DuelPhase.solo => 'Первый страж',
                          DuelPhase.pair => 'Два стража',
                          DuelPhase.won => 'Победа',
                          DuelPhase.lost => 'Дуэль проиграна',
                          DuelPhase.ready => 'Арена стражей',
                        }, style: Theme.of(context).textTheme.headlineSmall),
                        const Text(
                          'Победи одного стража, затем пару, чтобы открыть контакт.',
                        ),
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: GameWidget(game: game, autofocus: false),
                        ),
                        if (game.playing) ...[
                          ValueListenableBuilder(
                            valueListenable: game.status,
                            builder: (_, s, _) => Text(s),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '← → движение   ·   Пробел прыжок   ·   X рывок   ·   Z удар',
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              touch(Control.left, '←'),
                              touch(Control.right, '→'),
                              touch(Control.jump, 'Прыжок'),
                              touch(Control.dash, 'Рывок'),
                              touch(Control.strike, 'Удар'),
                            ],
                          ),
                        ] else if (phase == DuelPhase.won) ...[
                          SelectableText(profile.toString()),
                          TextButton(
                            onPressed: () => unawaited(launchUrl(profile)),
                            child: const Text('Открыть GitHub'),
                          ),
                        ] else
                          FilledButton(
                            onPressed: () {
                              game.start();
                              arenaFocus.requestFocus();
                            },
                            child: Text(
                              phase == DuelPhase.lost
                                  ? 'Попробовать ещё'
                                  : 'Начать дуэль',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
