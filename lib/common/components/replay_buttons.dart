import 'package:flutter/material.dart';

class ReplayButton extends StatelessWidget {
  const ReplayButton({
    super.key,
    required this.onPressed,
    this.trueMode = false,
    this.initial = false,
    this.compact = false,
  });
  final VoidCallback onPressed;
  final bool trueMode, initial, compact;
  @override
  Widget build(BuildContext context) {
    final label = Text(
      !trueMode
          ? 'Play again [R]'
          : initial
          ? 'True mode [T]'
          : 'Play again (True mode) [T]',
    );
    if (compact) return TextButton(onPressed: onPressed, child: label);
    return OutlinedButton(onPressed: onPressed, child: label);
  }
}
