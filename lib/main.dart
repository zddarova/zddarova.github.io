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
  @override
  void initState() {
    super.initState();
    game.phase.addListener(onPhaseChanged);
  }

  void onPhaseChanged() {
    if (game.phase.value != DuelPhase.won) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && game.phase.value == DuelPhase.won) openContacts();
    });
  }

  void openContacts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/contacts'),
        builder: (_) => const ContactsPage(),
      ),
    );
  }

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
    game.phase.removeListener(onPhaseChanged);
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
                        const Text('Flutter developer'),
                        const SizedBox(height: 16),
                        Text(switch (phase) {
                          DuelPhase.solo => 'The first sentinel',
                          DuelPhase.pair => 'The sentinel pair',
                          DuelPhase.won => 'Challenge cleared',
                          DuelPhase.lost => 'Defeated',
                          DuelPhase.ready => 'The sentinel challenge',
                        }, style: Theme.of(context).textTheme.headlineSmall),
                        if (phase == DuelPhase.ready)
                          const Text(
                            'To unlock Andrii’s contact details, defeat one sentinel, then face the other two together. Stay on the platform and strike as they recover.',
                          ),
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: GameWidget(game: game, autofocus: false),
                        ),
                        if (phase == DuelPhase.ready || game.playing)
                          const Text(
                            '← → Move   ·   Space Jump (hold for height)   ·   X Dash   ·   Z Strike',
                          ),
                        if (game.playing) ...[
                          ValueListenableBuilder(
                            valueListenable: game.status,
                            builder: (_, s, _) => Text(s),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              touch(Control.left, '←'),
                              touch(Control.right, '→'),
                              touch(Control.jump, 'Jump'),
                              touch(Control.dash, 'Dash'),
                              touch(Control.strike, 'Strike'),
                            ],
                          ),
                        ] else if (phase == DuelPhase.won) ...[
                          FilledButton(
                            onPressed: openContacts,
                            child: const Text('View contacts'),
                          ),
                        ] else
                          FilledButton(
                            onPressed: () {
                              game.start();
                              arenaFocus.requestFocus();
                            },
                            child: Text(
                              phase == DuelPhase.lost
                                  ? 'Try again'
                                  : 'Start challenge',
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

class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact details')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 60,
                  backgroundImage: AssetImage('assets/profile.png'),
                ),
                const SizedBox(height: 20),
                Text(
                  'Andrii Komarychev',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text('Flutter developer'),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton(
                      onPressed: () => unawaited(
                        launchUrl(
                          Uri.https(
                            'www.linkedin.com',
                            '/in/andrii-komarychev',
                          ),
                        ),
                      ),
                      child: const Text('LinkedIn'),
                    ),
                    OutlinedButton(
                      onPressed: () => unawaited(
                        launchUrl(Uri.https('github.com', '/zddarova')),
                      ),
                      child: const Text('GitHub'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
