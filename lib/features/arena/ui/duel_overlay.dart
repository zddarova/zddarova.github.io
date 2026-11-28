import 'package:flutter/material.dart';

import '../logic/arena_rules.dart';

import 'package:contact_duel/common/components/replay_buttons.dart';

class DuelOverlay extends StatelessWidget {
  const DuelOverlay({
    super.key,
    required this.phase,
    required this.armed,
    required this.trueModeUnlocked,
    required this.continueScreen,
    required this.startTrueMode,
    required this.replay,
  });
  final DuelPhase phase;
  final bool armed;
  final bool trueModeUnlocked;
  final VoidCallback continueScreen;
  final VoidCallback startTrueMode;
  final VoidCallback replay;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x85101613),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
              fontSize: (MediaQuery.sizeOf(context).width / 28).clamp(14, 38),
              color: const Color(0xffffe6b1),
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: armed
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: continueScreen,
                        child: Text(switch (phase) {
                          DuelPhase.won => 'View the prize',
                          DuelPhase.lost => 'Try again',
                          _ => 'Start challenge',
                        }),
                      ),
                      if (phase == DuelPhase.won)
                        ReplayButton(onPressed: replay),
                      if (trueModeUnlocked)
                        ReplayButton(
                          trueMode: true,
                          initial: phase == DuelPhase.ready,
                          onPressed: startTrueMode,
                        ),
                    ],
                  )
                : null,
          ),
        ],
      ),
    ),
  );
}
