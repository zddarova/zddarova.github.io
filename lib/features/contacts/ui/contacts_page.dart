import 'package:contact_duel/common/components/pixel_icon.dart';

import '../data/profile.dart';

import 'package:contact_duel/common/components/menu_actions.dart';

import 'package:flutter/material.dart';
import 'package:contact_duel/common/haptics/haptics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../arena/music_controller.dart';

import 'package:contact_duel/common/theme.dart';
import 'package:contact_duel/common/components/music_button.dart';
import 'package:contact_duel/common/components/replay_buttons.dart';
import 'package:contact_duel/features/arena/arena_controller.dart';

class ContactsPage extends ConsumerWidget {
  const ContactsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trueModeUnlocked = ref.watch(trueModeProvider);
    void back() => Navigator.of(context).pop();
    void replay() => Navigator.of(context).pop(false);
    void trueReplay() => Navigator.of(context).pop(true);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false):
            back,
        const SingleActivator(
          LogicalKeyboardKey.backspace,
          includeRepeats: false,
        ): back,
        const SingleActivator(LogicalKeyboardKey.keyM, includeRepeats: false):
            ref.read(musicMutedProvider.notifier).toggle,
        const SingleActivator(
          LogicalKeyboardKey.keyL,
          includeRepeats: false,
        ): () =>
            launchUrl(Profile.linkedIn, webOnlyWindowName: '_blank'),
        const SingleActivator(
          LogicalKeyboardKey.keyG,
          includeRepeats: false,
        ): () =>
            launchUrl(Profile.github, webOnlyWindowName: '_blank'),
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
                            hapticSurface(
                              IconButton(
                                tooltip: 'Back',
                                onPressed: back,
                                icon: PixelIcon.back.build(),
                              ),
                            ),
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
                        MenuActions(
                          children: [
                            Link(
                              uri: Profile.linkedIn,
                              target: LinkTarget.blank,
                              builder: (_, follow) => MenuButton(
                                'LinkedIn [L]',
                                follow,
                                primary: true,
                              ),
                            ),
                            Link(
                              uri: Profile.github,
                              target: LinkTarget.blank,
                              builder: (_, follow) => MenuButton(
                                'GitHub [G]',
                                follow,
                                primary: true,
                              ),
                            ),
                            ReplayButton(onPressed: replay),
                            if (trueModeUnlocked)
                              ReplayButton(
                                trueMode: true,
                                onPressed: trueReplay,
                              ),
                          ],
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
