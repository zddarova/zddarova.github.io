import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'warden.dart';
import 'score.dart';

const canvasColor = Color(0xff151815);
const panel = Color(0xff222720);
const accent = Color(0xffe4bd69);
const muted = Color(0xffafb5a7);
const display = TextStyle(
  fontFamily: 'Barlow Condensed',
  fontWeight: FontWeight.w700,
  height: .95,
);
const caption = TextStyle(color: muted, fontSize: 13, letterSpacing: .5);
final buttonStyle = ButtonStyle(
  shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 22, vertical: 16),
  ),
);

void main() => runApp(
  MaterialApp(
    title: 'Andrii · Flutter developer',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: canvasColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ).copyWith(primary: accent, onPrimary: canvasColor),
      appBarTheme: const AppBarTheme(backgroundColor: canvasColor),
      filledButtonTheme: FilledButtonThemeData(style: buttonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: buttonStyle),
    ),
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
  final score = ArenaScore();
  bool music = true;
  void updateScore() => score.update(
    playing: game.playing && music,
    pair: game.phase.value == DuelPhase.pair,
  );
  @override
  void initState() {
    super.initState();
    game.phase.addListener(onPhaseChanged);
  }

  void onPhaseChanged() {
    updateScore();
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
    score.dispose();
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
        color: panel,
        child: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1160),
              child: Focus(
                autofocus: true,
                focusNode: arenaFocus,
                onFocusChange: (focused) {
                  if (!focused) game.held.clear();
                },
                onKeyEvent: (_, event) {
                  if ((game.phase.value == DuelPhase.ready ||
                          game.phase.value == DuelPhase.lost) &&
                      event is KeyDownEvent) {
                    game.start();
                    return KeyEventResult.handled;
                  }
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
                    final waiting =
                        phase == DuelPhase.ready || phase == DuelPhase.lost;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              GameWidget(game: game, autofocus: false),
                              if (waiting)
                                Semantics(
                                  button: true,
                                  hint: 'Press any key or tap to start',
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      game.start();
                                      arenaFocus.requestFocus();
                                    },
                                    child: DecoratedBox(
                                      decoration: const BoxDecoration(
                                        color: Color(0x40101613),
                                      ),
                                      child: Center(
                                        child: LayoutBuilder(
                                          builder: (_, box) => Text(
                                            phase == DuelPhase.ready
                                                ? 'TAKE THE CHALLENGE\nTO UNLOCK CONTACT DETAILS'
                                                : 'DEFEATED\nPRESS ANY KEY TO RETRY',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontFamily: 'Share Tech Mono',
                                              fontSize: (box.maxWidth / 28)
                                                  .clamp(14, 38),
                                              height: 1.22,
                                              letterSpacing: 1.1,
                                              color: const Color(0xffffe6b1),
                                              shadows: const [
                                                Shadow(
                                                  color: Colors.black,
                                                  blurRadius: 10,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (game.playing)
                                Positioned(
                                  top: 10,
                                  left: 12,
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: Color(0xd0151815),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      child: ValueListenableBuilder(
                                        valueListenable: game.status,
                                        builder: (_, s, _) =>
                                            Text(s, style: caption),
                                      ),
                                    ),
                                  ),
                                ),
                              if (game.playing)
                                Positioned(
                                  right: 4,
                                  top: 0,
                                  child: IconButton(
                                    tooltip: music
                                        ? 'Mute music'
                                        : 'Enable music',
                                    onPressed: () {
                                      setState(() => music = !music);
                                      updateScore();
                                      arenaFocus.requestFocus();
                                    },
                                    icon: Icon(
                                      music
                                          ? Icons.volume_up_outlined
                                          : Icons.volume_off_outlined,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              if (phase == DuelPhase.won)
                                Center(
                                  child: FilledButton(
                                    onPressed: openContacts,
                                    child: const Text('View contacts'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            for (final entry in const {
                              '← →': 'Move',
                              'Space': 'Jump',
                              'X': 'Dash',
                              'Z': 'Strike',
                            }.entries)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontFamily: 'Share Tech Mono',
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(entry.value, style: caption),
                                ],
                              ),
                          ],
                        ),
                        if (game.playing &&
                            (MediaQuery.sizeOf(context).width < 700 ||
                                Theme.of(context).platform ==
                                    TargetPlatform.iOS ||
                                Theme.of(context).platform ==
                                    TargetPlatform.android)) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.center,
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
                        ],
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
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              decoration: const BoxDecoration(
                color: panel,
                border: Border(top: BorderSide(color: accent, width: 3)),
              ),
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
                    style: display.copyWith(fontSize: 44),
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
      ),
    );
  }
}
