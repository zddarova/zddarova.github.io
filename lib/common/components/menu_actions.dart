import 'package:flutter/material.dart';
import 'package:contact_duel/common/haptics/haptics.dart';

class MenuActions extends StatelessWidget {
  const MenuActions({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 224,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

class MenuButton extends StatelessWidget {
  const MenuButton(
    this.label,
    this.onPressed, {
    super.key,
    this.primary = false,
  });
  final bool primary;
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final button = primary
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton(onPressed: onPressed, child: Text(label));
    return onPressed == null ? button : HapticSurface(button);
  }
}
