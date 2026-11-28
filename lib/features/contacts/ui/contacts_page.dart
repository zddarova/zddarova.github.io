import '../data/profile.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/link.dart';
import 'package:contact_duel/common/theme.dart';
import 'package:contact_duel/common/components/music_button.dart';
import 'package:contact_duel/common/components/replay_buttons.dart';
import 'package:contact_duel/features/arena/arena_controller.dart';

class ContactsPage extends ConsumerWidget {
  const ContactsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trueModeUnlocked = ref.watch(trueModeProvider);
    void replay() => Navigator.of(context).pop(false);
    void trueReplay() => Navigator.of(context).pop(true);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false):
            replay,
        if (trueModeUnlocked)
          const SingleActivator(LogicalKeyboardKey.keyT, includeRepeats: false):
              trueReplay,
      },
      child: Focus(
        autofocus: true,
        child: SelectionArea(
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 480),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                    decoration: const BoxDecoration(
                      color: panel,
                      border: Border(top: BorderSide(color: accent, width: 3)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const BackButton(),
                            Text('Contact details', style: caption),
                            const MusicButton(),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const CircleAvatar(
                          radius: 60,
                          backgroundImage: AssetImage(Profile.avatar),
                        ),
                        const SizedBox(height: 28),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${Profile.name}\n',
                                style: display.copyWith(fontSize: 44),
                              ),
                              const TextSpan(
                                text: '\n',
                                style: TextStyle(fontSize: 10, height: 1.2),
                              ),
                              const TextSpan(
                                text: Profile.role,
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
                              uri: Profile.linkedIn,
                              target: LinkTarget.blank,
                              builder: (_, follow) => FilledButton(
                                onPressed: follow,
                                child: const Text('LinkedIn'),
                              ),
                            ),
                            Link(
                              uri: Profile.github,
                              target: LinkTarget.blank,
                              builder: (_, follow) => OutlinedButton(
                                onPressed: follow,
                                child: const Text('GitHub'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ReplayButton(
                          compact: true,
                          trueMode: false,
                          onPressed: replay,
                        ),
                        if (trueModeUnlocked)
                          ReplayButton(
                            compact: true,
                            trueMode: true,
                            onPressed: trueReplay,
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
