import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arena_controller.dart';
import '../logic/arena_rules.dart';
import '../logic/duel.dart';
import 'arena_page.dart';

enum ArenaPreview {
  start('Start', DuelPhase.ready),
  fight('Fight', DuelPhase.solo),
  loss('Defeat', DuelPhase.lost),
  win('Victory · 2 actions', DuelPhase.won),
  unlock('Victory · 3 actions', DuelPhase.won);

  const ArenaPreview(this.label, this.phase);
  final String label;
  final DuelPhase phase;
  String get path => '/preview/$name';
}

// A stationary snapshot lets successive screenshots be compared on the same frame.
class _PreviewDuel extends Duel {
  _PreviewDuel(ArenaPreview preview) {
    if (preview.phase != DuelPhase.ready) {
      start();
      for (var i = 0; i < 50; i++) {
        step();
      }
      if (preview.phase == DuelPhase.won) {
        bosses.clear();
      }
      if (preview.phase == DuelPhase.lost) {
        health.value = 0;
      }
      phase.value = preview.phase;
    }
  }
  @override
  void update(double dt) {}
}

class ArenaPreviewPage extends StatelessWidget {
  const ArenaPreviewPage(this.preview, {super.key});
  final ArenaPreview preview;
  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      duelProvider.overrideWith((ref) {
        final duel = _PreviewDuel(preview);
        ref.onDispose(() {
          duel.phase.dispose();
          duel.health.dispose();
        });
        return duel;
      }),
      screenReadyProvider.overrideWith(ScreenGate.new),
      duelHudProvider.overrideWith(DuelHudController.new),
      trueModeProvider.overrideWithBuild(
        (ref, _) => preview == ArenaPreview.unlock,
      ),
      prizeProvider.overrideWithBuild(
        (ref, _) => preview.phase == DuelPhase.won,
      ),
      unlockNoticeProvider.overrideWithBuild(
        (ref, _) => preview == ArenaPreview.unlock,
      ),
    ],
    child: Stack(
      children: [
        const ExcludeFocus(
          child: IgnorePointer(child: ArenaPage(preview: true)),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: SafeArea(
            child: Material(
              child: PopupMenuButton<ArenaPreview>(
                tooltip: 'Switch preview',
                icon: const Icon(Icons.tune),
                onSelected: (next) {
                  if (next != preview) {
                    Navigator.pushReplacementNamed(context, next.path);
                  }
                },
                itemBuilder: (_) => [
                  for (final item in ArenaPreview.values)
                    CheckedPopupMenuItem(
                      value: item,
                      checked: item == preview,
                      child: Text(item.label),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
