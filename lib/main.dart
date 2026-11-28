import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contact_duel/common/theme.dart';
import 'package:contact_duel/features/arena/ui/arena_page.dart';

void main() => runApp(
  ProviderScope(
    child: MaterialApp(
      title: 'hollow developer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: canvasColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
        ).copyWith(primary: accent, onPrimary: canvasColor),
        appBarTheme: const AppBarTheme(backgroundColor: canvasColor),
        filledButtonTheme: FilledButtonThemeData(style: buttonStyle),
        outlinedButtonTheme: OutlinedButtonThemeData(style: buttonStyle),
      ),
      home: const ArenaPage(),
    ),
  ),
);
