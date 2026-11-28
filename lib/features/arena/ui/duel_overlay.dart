import 'package:flutter/material.dart';

import '../logic/arena_rules.dart';

import 'package:contact_duel/common/theme.dart';

import 'package:contact_duel/common/components/replay_buttons.dart';

class DuelOverlay extends StatelessWidget {
  const DuelOverlay({
    super.key,
    required this.phase,
    required this.armed,
    required this.showUnlockNotice,
    required this.trueModeUnlocked,
    required this.continueScreen,
    required this.startTrueMode,
    required this.replay,
  });
  final DuelPhase phase;
  final bool armed;
  final bool showUnlockNotice;
  final bool trueModeUnlocked;
  final VoidCallback continueScreen;
  final VoidCallback startTrueMode;
  final VoidCallback replay;
  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      FilledButton(
        onPressed: continueScreen,
        child: Text(switch (phase) {
          DuelPhase.won => 'View prize [P]',
          DuelPhase.lost => 'Try again',
          _ => 'Start challenge',
        }),
      ),
      if (phase == DuelPhase.won) ReplayButton(onPressed: replay),
      if (trueModeUnlocked)
        ReplayButton(trueMode: true, onPressed: startTrueMode),
    ];
    return ColoredBox(
      color: const Color(0x85101613),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (phase == DuelPhase.won && showUnlockNotice) ...[
                Semantics(
                  liveRegion: true,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: panel,
                      border: Border.all(color: accent),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_open, size: 16, color: accent),
                          SizedBox(width: 8),
                          Text(
                            'True Mode unlocked',
                            style: TextStyle(
                              fontFamily: 'Share Tech Mono',
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                switch (phase) {
                  DuelPhase.ready =>
                    'TAKE THE CHALLENGE\nTO UNLOCK CONTACT DETAILS',
                  DuelPhase.won => 'Challenge passed',
                  _ => 'DEFEATED',
                },
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Share Tech Mono',
                  fontSize: (MediaQuery.sizeOf(context).width / 28).clamp(
                    14,
                    38,
                  ),
                  color: const Color(0xffffe6b1),
                ),
              ),
              if (!trueModeUnlocked) ...[
                const SizedBox(height: 8),
                const Text(
                  'Win without taking damage to unlock a secret.',
                  textAlign: TextAlign.center,
                  style: caption,
                ),
              ],
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: armed
                    ? actions.length == 3
                          ? SizedBox(
                              width: 188,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                spacing: 8,
                                children: actions,
                              ),
                            )
                          : Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              children: actions,
                            )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
