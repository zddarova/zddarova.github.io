import 'package:flutter/material.dart';
import 'package:contact_duel/common/theme.dart';

class ControlsLegend extends StatelessWidget {
  const ControlsLegend({super.key, required this.usingPad});
  final bool usingPad;
  @override
  Widget build(BuildContext context) => Wrap(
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
  );
}
