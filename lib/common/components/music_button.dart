import 'package:flutter/material.dart';
import 'package:contact_duel/common/haptics/haptics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contact_duel/common/theme.dart';
import 'package:contact_duel/features/arena/music_controller.dart';

class MusicButton extends ConsumerWidget {
  const MusicButton({super.key, this.onToggle});
  final VoidCallback? onToggle;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = ref.watch(musicMutedProvider);
    return hapticSurface(
      IconButton(
        tooltip: muted ? 'Enable music [M]' : 'Mute music [M]',
        onPressed: () {
          ref.read(musicMutedProvider.notifier).toggle();
          onToggle?.call();
        },
        icon: Icon(
          muted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
          color: accent,
        ),
      ),
    );
  }
}
