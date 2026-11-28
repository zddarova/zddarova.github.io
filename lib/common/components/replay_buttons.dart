import 'package:flutter/material.dart';

class ReplayButton extends StatelessWidget {
  const ReplayButton({
    super.key,
    required this.onPressed,
    this.trueMode = false,
    this.compact = false,
  });
  final VoidCallback onPressed;
  final bool trueMode, compact;
  @override
  Widget build(BuildContext context) {
    final label = Text(trueMode ? 'True Mode [T]' : 'Play again [R]');
    if (compact) return TextButton(onPressed: onPressed, child: label);
    return OutlinedButton(onPressed: onPressed, child: label);
  }
}
