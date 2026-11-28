import 'dart:math' as math;

import 'touch_controls.dart';
import 'controls_legend.dart';
import 'duel_overlay.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:contact_duel/features/arena/ui/arena_game.dart';
import 'package:contact_duel/features/arena/logic/arena_rules.dart';
import 'package:contact_duel/features/arena/arena_controller.dart';
import 'package:contact_duel/features/contacts/ui/contacts_page.dart';
import 'package:contact_duel/common/components/music_button.dart';

import 'player_hearts.dart';

import 'package:contact_duel/common/theme.dart';
import 'package:contact_duel/features/arena/logic/gamepad_input.dart';

class ArenaPage extends ConsumerStatefulWidget {
  const ArenaPage({super.key});
  @override
  ConsumerState<ArenaPage> createState() => _ArenaPageState();
}

class _ArenaPageState extends ConsumerState<ArenaPage>
    with SingleTickerProviderStateMixin {
  late final game = ref.read(duelProvider);
  late final renderer = ArenaGame(game);

  bool get trueModeUnlocked => ref.read(trueModeProvider);
  bool get armed => ref.read(screenReadyProvider);
  void startTrueMode() {
    if (!armed || !trueModeUnlocked || game.playing || contactsOpen) return;
    game.start(trueMode: true);
    arenaFocus.requestFocus();
  }

  bool contactsOpen = false;
  bool usingPad = false;
  final gamepad = GamepadInput();
  late final Ticker padTicker;

  @override
  void initState() {
    super.initState();

    padTicker = createTicker(pollPad)..start();
  }

  void continueScreen() {
    if (!armed || contactsOpen || game.playing) return;
    if (game.phase.value == DuelPhase.won) {
      openContacts();
    } else {
      game.start(trueMode: game.phase.value == DuelPhase.lost && game.trueMode);
      arenaFocus.requestFocus();
    }
  }

  Future<void> openContacts() async {
    contactsOpen = true;
    final replay = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: '/contacts'),
        builder: (_) => const ContactsPage(),
      ),
    );
    contactsOpen = false;
    if (!mounted) return;
    if (replay != null) game.start(trueMode: replay && trueModeUnlocked);
    arenaFocus.requestFocus();
  }

  void pollPad(Duration elapsed) {
    final input = gamepad.poll(elapsed);
    if (input == null) return;
    final pressed = input.pressed;
    if ((pressed.isNotEmpty || input.held.isNotEmpty) && !usingPad) {
      setState(() => usingPad = true);
    }
    if (!input.connected && usingPad) setState(() => usingPad = false);
    if (!contactsOpen) {
      if (game.playing) {
        for (final key in input.up) {
          game.input(key, false);
        }
        for (final key in input.down) {
          game.input(key, true);
        }
      } else if (trueModeUnlocked && pressed.contains(3)) {
        startTrueMode();
      } else if (game.phase.value != DuelPhase.won && pressed.isNotEmpty) {
        continueScreen();
      }
    }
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
    padTicker.dispose();
    arenaFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final armed = ref.watch(screenReadyProvider);
    final showUnlockNotice = ref.watch(unlockNoticeProvider);
    final trueModeUnlocked = ref.watch(trueModeProvider);
    final (:phase, :health) = ref.watch(duelHudProvider);
    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final platform = Theme.of(context).platform;
            final touchLayout =
                viewport.maxWidth < 700 ||
                platform == TargetPlatform.iOS ||
                platform == TargetPlatform.android ||
                (viewport.maxHeight < 520 && viewport.maxWidth < 1000);
            final touchPlaying = touchLayout && game.playing && !usingPad;
            final landscape = viewport.maxWidth > viewport.maxHeight;
            final inset = touchLayout ? 8.0 : 16.0;
            return Center(
              child: SingleChildScrollView(
                physics: touchPlaying
                    ? const NeverScrollableScrollPhysics()
                    : null,
                padding: EdgeInsets.all(inset),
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
                        if (event.logicalKey == LogicalKeyboardKey.keyT &&
                            trueModeUnlocked) {
                          startTrueMode();
                        } else if (event.logicalKey ==
                                LogicalKeyboardKey.keyR &&
                            game.phase.value == DuelPhase.won) {
                          if (armed) game.start();
                        } else if (game.phase.value != DuelPhase.won ||
                            event.logicalKey == LogicalKeyboardKey.keyP) {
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: touchPlaying && landscape
                                ? math.max(
                                    120.0,
                                    (viewport.maxHeight - 2 * inset - 150) *
                                        16 /
                                        9,
                                  )
                                : double.infinity,
                          ),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                GameWidget(game: renderer, autofocus: false),
                                if (!game.playing)
                                  DuelOverlay(
                                    phase: phase,
                                    armed: armed,
                                    showUnlockNotice: showUnlockNotice,
                                    trueModeUnlocked: trueModeUnlocked,
                                    continueScreen: continueScreen,
                                    startTrueMode: startTrueMode,
                                    replay: () {
                                      game.start();
                                      arenaFocus.requestFocus();
                                    },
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
                                        child: PlayerHearts(health: health),
                                      ),
                                    ),
                                  ),
                                if (phase != DuelPhase.ready)
                                  Positioned(
                                    right: 4,
                                    top: 0,
                                    child: MusicButton(
                                      onToggle: arenaFocus.requestFocus,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (!touchLayout || usingPad) ...[
                          const SizedBox(height: 16),
                          ControlsLegend(usingPad: usingPad),
                        ],
                        if (touchPlaying) ...[
                          SizedBox(
                            height: landscape
                                ? 8
                                : (viewport.maxHeight * .10).clamp(20, 85),
                          ),
                          TouchControls(input: game.input),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
