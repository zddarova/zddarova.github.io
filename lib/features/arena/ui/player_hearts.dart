import 'package:flutter/material.dart';
import 'package:contact_duel/common/theme.dart';

class PlayerHearts extends StatelessWidget {
  const PlayerHearts({super.key, required this.health});
  final int health;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Player HP $health of 5',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: const EdgeInsets.only(right: 3),
            child: Icon(
              i < health ? Icons.favorite : Icons.favorite_border,
              size: 19,
              color: i < health ? const Color(0xffff8279) : muted,
            ),
          ),
      ],
    ),
  );
}
