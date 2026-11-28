import 'package:flutter/material.dart';

const canvasColor = Color(0xff151815);
const panel = Color(0xff222720);
const accent = Color(0xffe4bd69);
const muted = Color(0xffafb5a7);
const display = TextStyle(
  fontFamily: 'Share Tech Mono',
  fontWeight: FontWeight.w700,
  height: .95,
);
const caption = TextStyle(color: muted, fontSize: 13, letterSpacing: .5);
final buttonStyle = ButtonStyle(
  enableFeedback: false,
  shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 22, vertical: 16),
  ),
);
