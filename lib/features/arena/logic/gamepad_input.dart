import '../data/pad.dart';
import 'arena_rules.dart';

class GamepadInput {
  Duration nextPadPoll = Duration.zero;
  Set<int> previousButtons = {};
  Set<Control> padHeld = {};

  ({
    bool connected,
    Set<int> pressed,
    Set<Control> held,
    Set<Control> down,
    Set<Control> up,
  })?
  poll(Duration elapsed) {
    if (elapsed < nextPadPoll) return null;
    ({Set<int> buttons, double axis})? pad;
    try {
      pad = readPad();
    } catch (_) {
      nextPadPoll = elapsed + const Duration(seconds: 1);
    }
    final buttons = pad?.buttons ?? <int>{};
    final pressed = buttons.difference(previousButtons);
    previousButtons = buttons;
    final axis = pad?.axis ?? 0;
    final current = <Control>{
      if (axis < -.35 || buttons.contains(14)) Control.left,
      if (axis > .35 || buttons.contains(15)) Control.right,
      if (buttons.contains(0)) Control.jump,
      if (buttons.contains(2)) Control.strike,
      if (buttons.contains(5) || buttons.contains(1)) Control.dash,
    };

    final down = current.difference(padHeld);
    final up = padHeld.difference(current);
    padHeld = current;
    return (
      connected: pad != null,
      pressed: pressed,
      held: current,
      down: down,
      up: up,
    );
  }
}
