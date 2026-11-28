import '../arena_layout.dart';

import 'touch_controls.dart';
import 'controls_legend.dart';
import 'duel_overlay.dart';

import 'package:flutter/material.dart';
import 'package:contact_duel/common/haptics/haptics.dart';
import 'package:url_launcher/link.dart';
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
import '../music_controller.dart';

import 'package:contact_duel/common/theme.dart';
import 'package:contact_duel/features/arena/logic/gamepad_input.dart';

class ArenaPage extends ConsumerStatefulWidget {
  const ArenaPage({super.key, this.preview = false});
  final bool preview;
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

  final gamepad = GamepadInput();
  late final Ticker padTicker;

  @override
  void initState() {
    super.initState();

    if (!widget.preview) {
      FocusManager.instance.addEarlyKeyEventHandler(handleExitKey);
    }
    padTicker = createTicker(pollPad)..start();
  }

  static const exitKeys = [
    SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false),
    SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false),
    SingleActivator(LogicalKeyboardKey.numpadEnter, includeRepeats: false),
  ];

  KeyEventResult handleExitKey(KeyEvent event) {
    if (!arenaFocus.hasFocus ||
        !game.playing ||
        !exitKeys.any((key) => key.accepts(event, HardwareKeyboard.instance))) {
      return KeyEventResult.ignored;
    }
    exitToMenu();
    return KeyEventResult.handled;
  }

  void exitToMenu() {
    game.leave();
    arenaFocus.requestFocus();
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
    if (contactsOpen || !armed) return;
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
    if (widget.preview) return;
    final input = gamepad.poll(elapsed);
    if (input == null) return;
    final pressed = input.pressed;
    if (pressed.isNotEmpty || input.held.isNotEmpty) {
      ref.read(gamepadActiveProvider.notifier).setActive(true);
    } else if (!input.connected && ref.read(gamepadActiveProvider)) {
      ref.read(gamepadActiveProvider.notifier).setActive(false);
    }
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
      } else if (game.phase.value == DuelPhase.ready && pressed.isNotEmpty ||
          game.phase.value == DuelPhase.lost && pressed.contains(9)) {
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
    if (!widget.preview) {
      FocusManager.instance.removeEarlyKeyEventHandler(handleExitKey);
    }
    padTicker.dispose();
    arenaFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final armed = ref.watch(screenReadyProvider);
    final showUnlockNotice = ref.watch(unlockNoticeProvider);
    final trueModeUnlocked = ref.watch(trueModeProvider);
    final prizeUnlocked = ref.watch(prizeProvider) || trueModeUnlocked;
    final (:phase, :health) = ref.watch(duelHudProvider);
    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            return Consumer(
              builder: (context, ref, _) {
                final layout = ref.watch(
                  arenaLayoutProvider((
                    width: viewport.maxWidth,
                    height: viewport.maxHeight,
                    platform: Theme.of(context).platform,
                  )),
                );
                final portrait =
                    layout.victoryMenu == VictoryMenuPosition.below;
                final detached =
                    portrait ||
                    phase == DuelPhase.won &&
                        layout.victoryMenu != VictoryMenuPosition.overlay;
                DuelOverlay menu(
                  DuelPhase screen, {
                  bool? unlocked,
                  bool? notice,
                  bool active = true,
                }) => DuelOverlay(
                  key: ValueKey((screen, active)),
                  detached: detached,
                  phase: screen,
                  armed: armed && active,
                  onFadeFinished: !active
                      ? () {}
                      : ref.read(screenReadyProvider.notifier).finishFade,
                  showUnlockNotice: notice ?? showUnlockNotice,
                  trueModeUnlocked: unlocked ?? trueModeUnlocked,
                  continueScreen: continueScreen,
                  viewPrize: prizeUnlocked ? openContacts : null,
                  startTrueMode: startTrueMode,
                  replay: () {
                    game.start();
                    arenaFocus.requestFocus();
                  },
                );
                final arena = ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: layout.arenaMaxWidth),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GameWidget(game: renderer, autofocus: false),
                        if (!game.playing && !detached) menu(phase),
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
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MusicButton(onToggle: arenaFocus.requestFocus),
                                if (game.playing)
                                  hapticSurface(
                                    IconButton(
                                      tooltip:
                                          'Exit to main menu [Esc / Enter]',
                                      icon: const Icon(
                                        Icons.close,
                                        color: accent,
                                      ),
                                      onPressed: exitToMenu,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
                final touch = IgnorePointer(
                  ignoring: !game.playing,
                  child: TouchControls(
                    active: game.playing && !widget.preview,
                    input: game.input,
                    size: layout.touchKeySize,
                  ),
                );
                final content = Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (layout.victoryMenu == VictoryMenuPosition.beside)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(width: layout.arenaMaxWidth, child: arena),
                          SizedBox(
                            width: (viewport.maxWidth - 2 * layout.inset) * .48,
                            child: detached
                                ? menu(phase)
                                : layout.controls == ControlDisplay.touch
                                ? touch
                                : const SizedBox.shrink(),
                          ),
                        ],
                      )
                    else ...[
                      if (!portrait) arena,
                      if (portrait) ...[
                        SizedBox(height: layout.controlGap),
                        IndexedStack(
                          alignment: Alignment.topCenter,
                          index: switch (phase) {
                            DuelPhase.ready => 0,
                            DuelPhase.lost => 2,
                            DuelPhase.won => trueModeUnlocked ? 4 : 3,
                            _ => 1,
                          },
                          children: [
                            menu(
                              DuelPhase.ready,
                              active: phase == DuelPhase.ready,
                            ),
                            if (layout.controls == ControlDisplay.gamepad)
                              const ControlsLegend(usingPad: true)
                            else
                              touch,
                            menu(
                              DuelPhase.lost,
                              active: phase == DuelPhase.lost,
                            ),
                            menu(
                              DuelPhase.won,
                              unlocked: false,
                              notice: false,
                              active:
                                  phase == DuelPhase.won && !trueModeUnlocked,
                            ),
                            menu(
                              DuelPhase.won,
                              unlocked: true,
                              notice:
                                  phase != DuelPhase.won || showUnlockNotice,
                              active:
                                  phase == DuelPhase.won && trueModeUnlocked,
                            ),
                          ],
                        ),
                      ],
                    ],
                    if (!portrait &&
                        (layout.controls == ControlDisplay.keyboard ||
                            layout.controls == ControlDisplay.gamepad)) ...[
                      const SizedBox(height: 16),
                      ControlsLegend(
                        usingPad: layout.controls == ControlDisplay.gamepad,
                      ),
                    ],
                    if (layout.controls == ControlDisplay.touch &&
                        layout.victoryMenu == VictoryMenuPosition.overlay) ...[
                      SizedBox(height: layout.controlGap),
                      touch,
                    ],
                    if (!portrait) ...[
                      const SizedBox(height: 16),
                      const _Tribute(),
                    ],
                  ],
                );
                return CallbackShortcuts(
                  bindings: {
                    if (phase != DuelPhase.ready)
                      const SingleActivator(
                        LogicalKeyboardKey.keyM,
                        includeRepeats: false,
                      ): ref
                          .read(musicMutedProvider.notifier)
                          .toggle,
                    if (armed && !game.playing) ...{
                      if (phase == DuelPhase.ready)
                        const SingleActivator(
                          LogicalKeyboardKey.keyS,
                          includeRepeats: false,
                        ): continueScreen,
                      if (phase == DuelPhase.won ||
                          phase == DuelPhase.ready && prizeUnlocked)
                        const SingleActivator(
                          LogicalKeyboardKey.keyP,
                          includeRepeats: false,
                        ): openContacts,
                      if (phase == DuelPhase.lost || phase == DuelPhase.won)
                        const SingleActivator(
                          LogicalKeyboardKey.keyR,
                          includeRepeats: false,
                        ): phase == DuelPhase.lost
                            ? continueScreen
                            : () => game.start(),
                      if (trueModeUnlocked)
                        const SingleActivator(
                          LogicalKeyboardKey.keyT,
                          includeRepeats: false,
                        ): startTrueMode,
                    },
                  },
                  child: Focus(
                    autofocus: true,
                    focusNode: arenaFocus,
                    onFocusChange: (focused) {
                      if (!focused) game.held.clear();
                    },
                    onKeyEvent: (_, event) {
                      if (layout.controls == ControlDisplay.gamepad &&
                          event is KeyDownEvent) {
                        ref
                            .read(gamepadActiveProvider.notifier)
                            .setActive(false);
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
                    child: portrait
                        ? Padding(
                            padding: EdgeInsets.all(layout.inset),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                arena,
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, space) =>
                                        SingleChildScrollView(
                                          physics:
                                              game.playing &&
                                                  layout.controls ==
                                                      ControlDisplay.touch
                                              ? const NeverScrollableScrollPhysics()
                                              : null,
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              minHeight: space.maxHeight,
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                content,
                                                const Padding(
                                                  padding: EdgeInsets.only(
                                                    top: 16,
                                                  ),
                                                  child: _Tribute(),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Align(
                            alignment:
                                layout.victoryMenu ==
                                    VictoryMenuPosition.overlay
                                ? Alignment.center
                                : Alignment.topCenter,
                            child: SingleChildScrollView(
                              padding: EdgeInsets.all(layout.inset),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1160,
                                ),
                                child: content,
                              ),
                            ),
                          ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Tribute extends StatelessWidget {
  const _Tribute();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 13, color: muted);
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(
            text: 'This mini-game is a tribute to my favorite game, ',
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Link(
              uri: Uri.https('www.hollowknight.com', '/'),
              target: LinkTarget.blank,
              builder: (_, follow) => InkWell(
                onTap: follow,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Hollow Knight',
                    style: style.copyWith(
                      color: accent,
                      decoration: TextDecoration.underline,
                      decorationColor: accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
      style: style,
      textAlign: TextAlign.center,
    );
  }
}
