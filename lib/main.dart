import 'features/arena/ui/arena_preview.dart';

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
        fontFamily: 'Share Tech Mono',
        brightness: Brightness.dark,
        scaffoldBackgroundColor: canvasColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
        ).copyWith(primary: accent, onPrimary: canvasColor),
        appBarTheme: const AppBarTheme(backgroundColor: canvasColor),
        iconButtonTheme: const IconButtonThemeData(
          style: ButtonStyle(enableFeedback: false),
        ),
        filledButtonTheme: FilledButtonThemeData(style: buttonStyle),
        outlinedButtonTheme: OutlinedButtonThemeData(style: buttonStyle),
      ),
      onGenerateRoute: (settings) {
        for (final view in ArenaPreview.values) {
          if (settings.name == view.path) {
            return PageRouteBuilder<void>(
              settings: settings,
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
              pageBuilder: (_, _, _) => ArenaPreviewPage(view),
            );
          }
        }
        return null;
      },
      home: const ArenaPage(),
    ),
  ),
);
