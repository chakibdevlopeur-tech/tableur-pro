// Thème Material de toute l'application, construit à partir des couleurs "Flagship"
// (mêmes couleurs que le tableau de bord). Pour changer l'allure générale : ici.

import 'package:flutter/material.dart';

import '../ui/dashboard/dash_theme.dart';

ThemeData construireTheme(DashTheme th) {
  final base = ColorScheme.fromSeed(
    seedColor: th.primary,
    brightness: th.night ? Brightness.dark : Brightness.light,
  );
  final scheme = base.copyWith(
    primary: th.primary,
    surface: th.card,
    onSurface: th.ink,
    outline: th.line,
    error: th.bad,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: th.night ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: th.bg,
    dividerColor: th.line,
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: th.surf2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: th.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: th.line),
      ),
    ),
  );
}
