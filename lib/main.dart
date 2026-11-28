import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff111d26),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Andrii',
                    style: TextStyle(fontSize: 52, fontFamily: 'serif'),
                  ),
                  const Text('Flutter-разработчик'),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text('Латунный страж', style: TextStyle(fontSize: 28)),
                  const Text(
                    'Разбей броню стража, чтобы открыть мои контакты. Парируй, когда бирюзовое кольцо совпадёт с золотым.',
                  ),
                  SizedBox(
                    height: 232,
                    child: GameWidget(game: game, autofocus: false),
                  ),
                  ValueListenableBuilder(
                    valueListenable: game.phase,
                    builder: (context, phase, _) {
                      if (phase == DuelPhase.won) {
                        return Column(
                          children: [
                            const Text('Страж повержен. Мой контакт открыт.'),
                            SelectableText(profile.toString()),
                            TextButton(
                              onPressed: () => unawaited(launchUrl(profile)),
                              child: const Text('Открыть GitHub'),
                            ),
                          ],
                        );
                      }
                      final playing = phase == DuelPhase.playing;
                      return Column(
                        children: [
                          if (playing)
                            ValueListenableBuilder(
                              valueListenable: game.status,
                              builder: (_, text, _) => Text(text),
                            ),
                          if (phase == DuelPhase.lost)
                            const Text('Страж выиграл дуэль.'),
                          const SizedBox(height: 10),
                          FilledButton(
                            autofocus: true,
                            onPressed: playing ? game.parry : game.start,
                            child: Text(
                              playing
                                  ? 'Парировать'
                                  : phase == DuelPhase.lost
                                  ? 'Попробовать ещё'
                                  : 'Начать дуэль',
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
