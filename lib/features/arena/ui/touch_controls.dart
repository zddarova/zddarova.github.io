import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:contact_duel/common/theme.dart';

import '../logic/arena_rules.dart';

class TouchControls extends StatefulWidget {
  const TouchControls({super.key, required this.input});
  final void Function(Control, bool) input;
  @override
  State<TouchControls> createState() => _TouchControlsState();
}

class _TouchControlsState extends State<TouchControls> {
  final held = <int, Control>{};

  void change(int pointer, Control? next) {
    final previous = held[pointer];
    if (previous == next) return;
    held.remove(pointer);
    if (previous != null && !held.containsValue(previous)) {
      widget.input(previous, false);
    }
    if (next != null) {
      if (!held.containsValue(next)) widget.input(next, true);
      held[pointer] = next;
    }
    setState(() {});
  }

  @override
  void dispose() {
    for (final control in held.values.toSet()) {
      widget.input(control, false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, bounds) {
      final size = math.min(64.0, (bounds.maxWidth - 32) / 4);
      Widget key(Control control, String label) {
        final active = held.containsValue(control);
        return Semantics(
          button: true,
          label: control.name,
          onTap: () {
            widget.input(control, true);
            widget.input(control, false);
          },
          child: ExcludeSemantics(
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? accent : panel,
                border: Border.all(
                  color: active || control == Control.jump
                      ? accent
                      : muted.withValues(alpha: .45),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: active
                      ? canvasColor
                      : control == Control.jump
                      ? accent
                      : null,
                  fontSize: control == Control.left || control == Control.right
                      ? 24
                      : 14,
                ),
              ),
            ),
          ),
        );
      }

      Widget action(Control control, String label) => Listener(
        onPointerDown: (e) => change(e.pointer, control),
        onPointerUp: (e) => change(e.pointer, null),
        onPointerCancel: (e) => change(e.pointer, null),
        child: key(control, label),
      );
      Control? direction(Offset local) {
        if (local.dy < 0 ||
            local.dy > size ||
            local.dx < 0 ||
            local.dx > size * 2 + 6) {
          return null;
        }
        return local.dx < size + 3 ? Control.left : Control.right;
      }

      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => change(e.pointer, direction(e.localPosition)),
            onPointerMove: (e) => change(e.pointer, direction(e.localPosition)),
            onPointerUp: (e) => change(e.pointer, null),
            onPointerCancel: (e) => change(e.pointer, null),
            child: Row(
              spacing: 6,
              children: [key(Control.left, '←'), key(Control.right, '→')],
            ),
          ),
          Column(
            spacing: 6,
            children: [
              action(Control.dash, 'Dash'),
              Row(
                spacing: 6,
                children: [
                  action(Control.strike, 'Strike'),
                  action(Control.jump, 'Jump'),
                ],
              ),
            ],
          ),
        ],
      );
    },
  );
}
