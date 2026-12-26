import 'package:flutter/material.dart';

const serversPrimary = Color(0xFF4F46E5);
const serversText = Color(0xFF111827);
const serversMutedText = Color(0xFF4B5563);
const serversLine = Color(0xFFE5E7EB);

/// Light look of the server screens, matching the main menu.
final serversTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: serversPrimary).copyWith(
    primary: serversPrimary,
    surface: Colors.white,
    onSurface: serversText,
    onSurfaceVariant: serversMutedText,
    outlineVariant: serversLine,
    surfaceContainerHighest: const Color(0xFFEEF2FF),
  ),
  scaffoldBackgroundColor: const Color(0xFFF5F7FA),
  canvasColor: const Color(0xFFF5F7FA),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: serversText,
    surfaceTintColor: Colors.transparent,
    shape: Border(bottom: BorderSide(color: serversLine)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    labelStyle: const TextStyle(color: serversMutedText),
    hintStyle: const TextStyle(color: Color(0xFF6B7280)),
    helperStyle: const TextStyle(color: serversMutedText),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFCBD0DA)),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
  ),
  filledButtonTheme: FilledButtonThemeData(style: _buttonStyle),
  outlinedButtonTheme: OutlinedButtonThemeData(style: _buttonStyle),
);

final _buttonStyle = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(96, 44)),
  shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
);
