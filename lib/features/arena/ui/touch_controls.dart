import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contact_duel/common/theme.dart';

import 'package:flutter/gestures.dart';

import '../logic/arena_rules.dart';

import 'package:contact_duel/common/haptics/haptics.dart';

import '../data/touch_defaults_stub.dart'
    if (dart.library.js_interop) '../data/touch_defaults_web.dart';

class TouchControls extends ConsumerStatefulWidget {
  const TouchControls({
    super.key,
    required this.size,
    required this.input,
    required this.active,
  });
  final bool active;
  final double size;
  final void Function(Control, bool) input;
  @override
  ConsumerState<TouchControls> createState() => _TouchControlsState();
}

class _TouchControlsState extends ConsumerState<TouchControls> {
  late final VoidCallback restoreTouchDefaults;
  @override
  void initState() {
    super.initState();
    restoreTouchDefaults = suppressTouchDefaults((x, y) {
      final result = HitTestResult();
      WidgetsBinding.instance.hitTestInView(
        result,
        Offset(x, y),
        View.of(context).viewId,
      );
      final row = context.findRenderObject();
      return result.path.any((entry) => identical(entry.target, row));
    });
  }

  final held = <int, Control>{};

  void change(int pointer, Control? next, {bool touch = false}) {
    final previous = held[pointer];
    if (previous == next) return;
    held.remove(pointer);
    if (previous != null && !held.containsValue(previous)) {
      widget.input(previous, false);
    }
    if (next != null) {
      final newlyPressed = !held.containsValue(next);
      held[pointer] = next;
      if (newlyPressed) {
        widget.input(next, true);
        if (widget.active && touch) ref.read(hapticsControllerProvider).press();
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    restoreTouchDefaults();
    for (final control in held.values.toSet()) {
      widget.input(control, false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    Widget key(Control control, [String? label]) {
      final active = held.containsValue(control);
      return Semantics(
        key: ValueKey(control),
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
            child: label == null
                ? CustomPaint(
                    size: Size.square(size * .34),
                    painter: _DirectionPainter(
                      control == Control.right,
                      active
                          ? canvasColor
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      color: active
                          ? canvasColor
                          : control == Control.jump
                          ? accent
                          : null,
                      fontSize: 17,
                    ),
                  ),
          ),
        ),
      );
    }

    Widget action(Control control, String label) => Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) =>
          change(e.pointer, control, touch: e.kind == PointerDeviceKind.touch),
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
          onPointerDown: (e) => change(
            e.pointer,
            direction(e.localPosition),
            touch: e.kind == PointerDeviceKind.touch,
          ),
          onPointerMove: (e) => change(
            e.pointer,
            direction(e.localPosition),
            touch: e.kind == PointerDeviceKind.touch,
          ),
          onPointerUp: (e) => change(e.pointer, null),
          onPointerCancel: (e) => change(e.pointer, null),
          child: Row(
            spacing: 6,
            children: [key(Control.left), key(Control.right)],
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
  }
}

class _DirectionPainter extends CustomPainter {
  const _DirectionPainter(this.right, this.color);
  final bool right;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final unit = size.shortestSide;
    canvas.scale(right ? unit : -unit, unit);
    final ink = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = .09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(const Offset(-.40, 0), const Offset(.38, 0), ink);
    canvas.drawPath(
      Path()
        ..moveTo(.11, -.27)
        ..lineTo(.38, 0)
        ..lineTo(.11, .27),
      ink,
    );
  }

  @override
  bool shouldRepaint(_DirectionPainter old) =>
      old.right != right || old.color != color;
}
