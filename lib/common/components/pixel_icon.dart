import 'package:flutter/widgets.dart';

import '../theme.dart';

enum PixelIcon {
  back('arrow-left'),
  sound('volume-2'),
  muted('volume-x');

  const PixelIcon(this.asset);
  final String asset;

  Widget build() => Image.asset(
    'assets/pixel_icons/$asset.png',
    width: 24,
    height: 24,
    color: accent,
    filterQuality: FilterQuality.none,
    excludeFromSemantics: true,
  );
}
