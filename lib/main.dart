import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/link.dart';

import 'warden.dart';
import 'score.dart';
import 'pad.dart';

import 'package:flutter/scheduler.dart';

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
    title: 'hollow developer',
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

class _CardPageState extends State<CardPage>
    with SingleTickerProviderStateMixin {
  final game = Warden();
  final score = ArenaScore();
  final mutedMusic = ValueNotifier(false);

  Widget musicButton() => ValueListenableBuilder<bool>(
    valueListenable: mutedMusic,
    builder: (_, muted, _) => IconButton(
      tooltip: muted ? 'Enable music' : 'Mute music',
      onPressed: () {
        mutedMusic.value = !muted;
        score.setMuted(!muted);
        if (!contactsOpen) arenaFocus.requestFocus();
      },
      icon: Icon(
        muted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
        color: accent,
      ),
    ),
  );
  Timer? gateTimer;
  bool armed = false;
  bool contactsOpen = false;
  bool usingPad = false;
  bool padAvailable = true;
  Set<int> previousButtons = {};
  Set<Control> padHeld = {};
  late final Ticker padTicker;

  @override
  void initState() {
    super.initState();
    game.phase.addListener(onPhaseChanged);
    armAfterPause();
    padTicker = createTicker(pollPad)..start();
  }

  void armAfterPause() {
    gateTimer?.cancel();
    armed = false;
    gateTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => armed = true);
    });
  }

  void onPhaseChanged() {
    if (game.phase.value == DuelPhase.solo) score.start();
    if (game.phase.value == DuelPhase.pair) score.enterPair();
    if (!game.playing) armAfterPause();
  }

  void continueScreen() {
    if (!armed || contactsOpen || game.playing) return;
    if (game.phase.value == DuelPhase.won) {
      openContacts();
    } else {
      game.start();
      arenaFocus.requestFocus();
    }
  }

  Future<void> openContacts() async {
    contactsOpen = true;
    final replay = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: '/contacts'),
        builder: (_) => ContactsPage(musicButton: musicButton()),
      ),
    );
    contactsOpen = false;
    if (!mounted) return;
    if (replay == true) game.start();
    arenaFocus.requestFocus();
  }

  void pollPad(Duration _) {
    if (!padAvailable) return;
    ({Set<int> buttons, double axis})? pad;
    try {
      pad = readPad();
    } catch (_) {
      padAvailable = false;
    }
    final buttons = pad?.buttons ?? <int>{};
    final pressed = buttons.difference(previousButtons);
    previousButtons = buttons;
    final axis = pad?.axis ?? 0;
    final current = <Control>{
      if (axis < -.35 || buttons.contains(14)) Control.left,
      if (axis > .35 || buttons.contains(15)) Control.right,
      if (buttons.contains(0)) Control.jump,
      if (buttons.contains(2)) Control.strike,
      if (buttons.contains(5) || buttons.contains(1)) Control.dash,
    };
    if ((pressed.isNotEmpty || current.isNotEmpty) && !usingPad) {
      setState(() => usingPad = true);
    }
    if (pad == null && usingPad) setState(() => usingPad = false);
    if (!contactsOpen) {
      if (game.playing) {
        for (final key in padHeld.difference(current)) {
          game.input(key, false);
        }
        for (final key in current.difference(padHeld)) {
          game.input(key, true);
        }
      } else if (pressed.isNotEmpty) {
        continueScreen();
      }
    }
    padHeld = current;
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
    gateTimer?.cancel();
    padTicker.dispose();
    mutedMusic.dispose();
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
                  if (usingPad && event is KeyDownEvent) {
                    setState(() => usingPad = false);
                  }
                  if (!game.playing && event is KeyDownEvent) {
                    if (event.logicalKey == LogicalKeyboardKey.keyR &&
                        game.phase.value == DuelPhase.won) {
                      if (armed) game.start();
                    } else {
                      continueScreen();
                    }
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
                    final waiting = !game.playing;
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
                                ColoredBox(
                                  color: const Color(0x85101613),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          switch (phase) {
                                            DuelPhase.ready => 'TAKE THE CHALLENGE\nTO UNLOCK CONTACT DETAILS',
                                            DuelPhase.won => 'Challenge passed',
                                            _ => 'DEFEATED',
                                          },
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontFamily: 'Share Tech Mono',
                                            fontSize:
                                                (MediaQuery.sizeOf(context)
                                                            .width /
                                                        28)
                                                    .clamp(14, 38),
                                            color: const Color(0xffffe6b1),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 44,
                                          ),
                                          child: armed
                                              ? Wrap(
                                                  alignment:
                                                      WrapAlignment.center,
                                                  spacing: 8,
                                                  children: [
                                                    FilledButton(
                                                      onPressed: continueScreen,
                                                      child: Text(
                                                        switch (phase) {
                                                          DuelPhase.won =>
                                                            'View the prize',
                                                          DuelPhase.lost =>
                                                            'Try again',
                                                          _ =>
                                                            'Start challenge',
                                                        },
                                                      ),
                                                    ),
                                                    if (phase == DuelPhase.won)
                                                      OutlinedButton(
                                                        onPressed: () {
                                                          game.start();
                                                          arenaFocus
                                                              .requestFocus();
                                                        },
                                                        child: const Text(
                                                          'Play again (R)',
                                                        ),
                                                      ),
                                                  ],
                                                )
                                              : null,
                                        ),
                                      ],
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
                                        builder: (_, s, _) => Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Semantics(
                                              label:
                                                  'Player HP ${game.lives} of 5',
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  for (int i = 0; i < 5; i++)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            right: 3,
                                                          ),
                                                      child: Icon(
                                                        i < game.lives
                                                            ? Icons.favorite
                                                            : Icons
                                                                  .favorite_border,
                                                        size: 19,
                                                        color: i < game.lives
                                                            ? const Color(
                                                                0xffff8279,
                                                              )
                                                            : muted,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (phase != DuelPhase.ready)
                                Positioned(
                                  right: 4,
                                  top: 0,
                                  child: musicButton(),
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
                            for (final entry
                                in (usingPad
                                        ? const {
                                            'Stick / D-pad': 'Move',
                                            'A / ×': 'Jump ×2',
                                            'RB / R1': 'Dash',
                                            'X / □': 'Strike',
                                          }
                                        : const {
                                            '← →': 'Move',
                                            'Space': 'Jump ×2',
                                            'X': 'Dash',
                                            'Z': 'Strike',
                                          })
                                    .entries)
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
  const ContactsPage({super.key, required this.musicButton});
  final Widget musicButton;

  @override
  Widget build(BuildContext context) {
    void replay() => Navigator.of(context).pop(true);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false):
            replay,
      },
      child: Focus(
        autofocus: true,
        child: SelectionArea(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Contact details'),
              actions: [musicButton],
            ),
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 480),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 40,
                    ),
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
                        const SizedBox(height: 28),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Andrii K\n',
                                style: display.copyWith(fontSize: 44),
                              ),
                              const TextSpan(
                                text: '\n',
                                style: TextStyle(fontSize: 10, height: 1.2),
                              ),
                              const TextSpan(
                                text:
                                    'Lead Product Engineer (Mobile & Backend)',
                                style: TextStyle(height: 1.45, color: muted),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            Link(
                              uri: Uri.https(
                                'www.linkedin.com',
                                '/in/andrii-komarychev',
                              ),
                              target: LinkTarget.blank,
                              builder: (_, follow) => FilledButton(
                                onPressed: follow,
                                child: const Text('LinkedIn'),
                              ),
                            ),
                            Link(
                              uri: Uri.https('github.com', '/zddarova'),
                              target: LinkTarget.blank,
                              builder: (_, follow) => OutlinedButton(
                                onPressed: follow,
                                child: const Text('GitHub'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: replay,
                          child: const Text('Play again (R)'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
