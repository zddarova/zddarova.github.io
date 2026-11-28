import 'dart:ui';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:contact_duel/features/arena/logic/duel.dart';
import 'package:contact_duel/features/arena/logic/arena_rules.dart';

const bossColors = [0xfff3ac66, 0xffed808d, 0xffac91ea];

class ArenaGame extends FlameGame {
  ArenaGame(this.duel);
  final Duel duel;
  @override
  void update(double dt) {
    super.update(dt);
    duel.update(dt);
  }

  @override
  Color backgroundColor() => const Color(0xff101c25);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final scale = math.min(size.x / arenaWidth, size.y / 216);
    canvas.save();
    canvas.translate(
      (size.x - arenaWidth * scale) / 2,
      (size.y - 216 * scale) / 2,
    );
    canvas.scale(scale);
    final paint = Paint();
    void box(Rect bounds, int color) =>
        canvas.drawRect(bounds, paint..color = Color(color));
    final backdrop = const Rect.fromLTWH(0, 0, arenaWidth, 216);
    canvas.clipRect(backdrop);
    canvas.drawRect(
      backdrop,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, 0),
          const Offset(250, 210),
          const [Color(0xff454c40), Color(0xff262d28), Color(0xff101613)],
          const [0, .56, 1],
        ),
    );
    void line(Offset a, Offset b, int color, double width) {
      canvas.drawLine(
        a,
        b,
        paint
          ..color = Color(color)
          ..strokeWidth = width,
      );
    }

    // Backlit clerestory behind the steel gantries.
    for (var i = 0; i < 8; i++) {
      final left = i * 54.0 - 20;
      box(Rect.fromLTWH(left, 18, 42, 48), 0xff41493c);
      line(Offset(left, 18), Offset(left + 42, 66), 0xff262e28, 2);
      box(Rect.fromLTWH(left + 4, 20, 33, 1.5), 0xffa59865);
      line(Offset(left, 69), Offset(left - 18, 159), 0xff242b24, 5);
    }
    for (var i = 0; i < 10; i++) {
      final x = i * 48.0;
      line(Offset(x, 0), Offset(x + 48, 18), 0xff171f1b, 2);
      line(Offset(x + 48, 18), Offset(x + 48, 0), 0xff171f1b, 3);
    }
    box(const Rect.fromLTWH(0, 14, 384, 4), 0xff1a211d);
    box(const Rect.fromLTWH(0, 69, 384, 3), 0xff262e28);
    for (final origin in [48.0, 156.0, 264.0]) {
      final light = Path()
        ..moveTo(origin, 25)
        ..lineTo(origin + 21, 25)
        ..lineTo(origin + 108, floor)
        ..lineTo(origin + 54, floor)
        ..close();
      canvas.drawPath(light, paint..color = const Color(0x0dd9cb93));
    }
    for (final left in [16.0, 348.0]) {
      box(Rect.fromLTWH(left, 82, 18, 101), 0xff171e1a);
      for (var i = 0; i < 7; i++) {
        box(Rect.fromLTWH(left + 3, 88 + i * 9, 12, 2), 0xff343c32);
      }
    }
    // The inner face meets the side of a sentinel in its wall-cast pose.
    for (final edge in [wallWidth, arenaWidth - wallWidth]) {
      final inward = edge == wallWidth ? 1 : -1;
      final outer = edge - inward * wallWidth;
      box(
        Rect.fromLTRB(
          math.min(outer, edge),
          17,
          math.max(outer, edge),
          floor - 14,
        ),
        0xff333c34,
      );
      line(Offset(edge, 17), Offset(edge, floor - 14), 0xffa79e7a, 1.3);
      for (double h = 32; h < floor - 18; h += 16) {
        line(Offset(outer, h - 3), Offset(edge, h), 0xff777d67, 1.5);
      }
    }
    void eyes(double cx, double cy, int direction, double radius) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(direction * radius / 19, radius / 19);
      box(const Rect.fromLTWH(-3, -5, 6, 6), 0xff183431);
      box(const Rect.fromLTWH(8, -8, 8, 10), 0xff183431);
      box(const Rect.fromLTWH(1, -4, 2, 3), 0xfffff1b7);
      box(const Rect.fromLTWH(13, -6, 3, 5), 0xfffff1b7);
      canvas.restore();
    }

    for (var i = 0; i < 3; i++) {
      final seatX = arenaWidth / 2 + (i - 1) * 42;
      box(Rect.fromLTWH(seatX - 12, 58, 24, 4), 0xff45535a);
      final occupant = duel.occupantOf(i);
      if (occupant == ThroneOccupant.fighting) continue;
      final defeated = occupant == ThroneOccupant.defeated;
      final tint = Color.lerp(
        const Color(0xff101c25),
        Color(bossColors[i]),
        defeated ? .50 : .60,
      )!.toARGB32();
      if (defeated) {
        canvas.save();
        canvas.translate(seatX, 52);
        canvas.rotate(i == 2 ? -.13 : .13);
        box(const Rect.fromLTWH(-7, -5, 14, 10), tint);
        for (final eyeX in [-3.0, 3.0]) {
          line(
            Offset(eyeX - 1.5, -2.5),
            Offset(eyeX + 1.5, .5),
            0xff171c18,
            1.3,
          );
          line(
            Offset(eyeX + 1.5, -2.5),
            Offset(eyeX - 1.5, .5),
            0xff171c18,
            1.3,
          );
        }
        canvas.restore();
      } else {
        box(Rect.fromLTWH(seatX - 7, 44, 14, 14), tint);
        eyes(seatX, 51, seatX > duel.x ? -1 : 1, 7);
      }
    }
    // Empty fourth perch: the snapped outer section hangs below the intact row.
    final brokenX = arenaWidth / 2 + 2 * 42;
    box(Rect.fromLTWH(brokenX - 12, 58, 9, 4), 0xff45535a);
    line(Offset(brokenX - 4, 60), Offset(brokenX + 1, 65), 0xff91876d, 1.2);
    canvas.save();
    canvas.translate(brokenX + 1, 64);
    canvas.rotate(.43);
    box(const Rect.fromLTWH(0, 0, 12, 4), 0xff45535a);
    canvas.restore();
    for (final start in [wallWidth, ledgeRight]) {
      for (double i = 0; i < ledgeLeft - wallWidth; i += 9) {
        final spike = Path()
          ..moveTo(start + i, floor + 12)
          ..lineTo(start + i + 4.5, floor)
          ..lineTo(start + i + 9, floor + 12)
          ..close();
        canvas.drawPath(spike, paint..color = const Color(0xffc89183));
      }
    }
    box(const Rect.fromLTRB(ledgeLeft, floor, ledgeRight, 216), 0xff333930);
    box(
      const Rect.fromLTRB(ledgeLeft, floor, ledgeRight, floor + 2),
      0xffc4ac76,
    );
    for (double i = ledgeLeft + 10; i < ledgeRight - 5; i += 22) {
      line(Offset(i, floor + 7), Offset(i - 7, floor + 15), 0xff555b48, 2);
    }
    for (final b in duel.bosses.where((b) => b.visible)) {
      final color = bossColors[b.id];
      if (b.elapsed < b.windup) {
        if (b.move == Move.plunge) {
          box(Rect.fromLTWH(b.x - 12, floor - 2, 24, 2), color);
        }
        if (b.move == Move.rush) {
          box(
            Rect.fromLTWH(b.x + (b.side > 0 ? 12 : -26), b.y - 1, 14, 2),
            color,
          );
        }
      }
      final flashing = duel.impacts.any(
        (hit) => hit.sentinelId == b.id && hit.age < .08,
      );
      box(b.body, flashing ? 0xffffefcf : color);
      final direction = b.move == Move.plunge
          ? (duel.x < b.x ? -1 : 1)
          : b.side;
      eyes(b.x, b.y, direction, bossRadius);
      final shot = b.projectile;
      if (shot != null) box(shot, color);
    }
    if (duel.immunity <= 0 || (duel.immunity * 12).floor().isEven) {
      box(duel.player, 0xffa4eddf);
      eyes(duel.x, duel.player.center.dy, duel.facing.toInt(), 7);
    }
    if (duel.strikeTime > 0) {
      final progress = (1 - duel.strikeTime / .17).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(duel.x, duel.y - 8);
      canvas.scale(duel.swingFacing, 1);
      canvas.rotate(-.6 + progress * 1.2);
      final slash = Path()
        ..moveTo(6, -17)
        ..quadraticBezierTo(45, -6, 10, 18)
        ..quadraticBezierTo(32, -2, 6, -17)
        ..close();
      canvas.drawPath(
        slash,
        Paint()
          ..color = const Color(0xffffe9b0)
              .withValues(alpha: 1 - progress * .6),
      );
      canvas.restore();
    }
    for (final hit in duel.impacts) {
      final t = hit.age / HitImpact.duration;
      final ink = const Color(0xffffdd96).withValues(alpha: 1 - t).toARGB32();
      for (final direction in const [
        Offset(-.8, -.6),
        Offset(.7, -.8),
        Offset(.9, .45),
        Offset(-.55, .8),
      ]) {
        line(
          hit.position + direction * (2 + 12 * t),
          hit.position + direction * (9 + 9 * t),
          ink,
          1.8 - t,
        );
      }
    }
    canvas.restore();
  }
}
