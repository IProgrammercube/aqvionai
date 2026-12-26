import 'package:flutter/material.dart';

const terminalBackground = Color(0xFF0B1120);
const terminalPanel = Color(0xFF0F172A);
const terminalSurface = Color(0xFF1E293B);
const terminalLine = Color(0xFF2B3A52);
const terminalText = Color(0xFFE2E8F0);
const terminalMuted = Color(0xFF94A3B8);
const terminalAccent = Color(0xFF818CF8);
const terminalGreen = Color(0xFF4ADE80);
const terminalAmber = Color(0xFFFBBF24);
const terminalRed = Color(0xFFF87171);

/// Fixed-width text, so columns such as those of `ls -l` line up. Each
/// platform uses the first of these fonts that it has.
const terminalMono = TextStyle(
  fontFamily: 'Menlo',
  fontFamilyFallback: ['Consolas', 'Roboto Mono', 'monospace', 'Courier New'],
  fontSize: 13.5,
  height: 1.5,
  color: terminalText,
);

final terminalTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF4F46E5),
    brightness: Brightness.dark,
  ).copyWith(primary: terminalAccent, surface: terminalPanel),
  scaffoldBackgroundColor: terminalBackground,
  appBarTheme: const AppBarTheme(
    backgroundColor: terminalPanel,
    foregroundColor: terminalText,
    surfaceTintColor: Colors.transparent,
    shape: Border(bottom: BorderSide(color: terminalLine)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: terminalBackground,
    isDense: true,
    labelStyle: const TextStyle(color: terminalMuted),
    hintStyle: const TextStyle(color: terminalMuted),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: terminalLine),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFF4F46E5),
      foregroundColor: Colors.white,
      minimumSize: const Size(96, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: terminalText,
      side: const BorderSide(color: terminalLine),
      minimumSize: const Size(96, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
);
