import 'package:flutter/material.dart';

import 'menu_actions.dart';

class ReplayButton extends StatelessWidget {
  const ReplayButton({
    super.key,
    required this.onPressed,
    this.trueMode = false,
  });
  final VoidCallback? onPressed;
  final bool trueMode;
  @override
  Widget build(BuildContext context) {
    return MenuButton(trueMode ? 'True Mode [T]' : 'Play again [R]', onPressed);
  }
}
