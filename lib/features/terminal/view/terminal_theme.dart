import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';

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

/// Each platform uses the first of these fixed-width fonts that it has.
const terminalTextStyle = TerminalStyle(
  fontSize: 13.5,
  height: 1.35,
  fontFamily: 'Menlo',
  fontFamilyFallback: [
    'Consolas',
    'Roboto Mono',
    'monospace',
    'Courier New',
    'Noto Color Emoji',
  ],
);

/// Colours that programs on the server can use.
const terminalColors = TerminalTheme(
  cursor: terminalAccent,
  selection: Color(0x66818CF8),
  foreground: terminalText,
  background: terminalPanel,
  black: Color(0xFF1E293B),
  red: terminalRed,
  green: terminalGreen,
  yellow: terminalAmber,
  blue: Color(0xFF60A5FA),
  magenta: Color(0xFFC084FC),
  cyan: Color(0xFF22D3EE),
  white: terminalText,
  brightBlack: Color(0xFF64748B),
  brightRed: Color(0xFFFCA5A5),
  brightGreen: Color(0xFF86EFAC),
  brightYellow: Color(0xFFFDE68A),
  brightBlue: Color(0xFF93C5FD),
  brightMagenta: Color(0xFFD8B4FE),
  brightCyan: Color(0xFF67E8F9),
  brightWhite: Colors.white,
  searchHitBackground: terminalAmber,
  searchHitBackgroundCurrent: terminalGreen,
  searchHitForeground: Colors.black,
);

final terminalTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF4F46E5),
    brightness: Brightness.dark,
  ).copyWith(
    primary: terminalAccent,
    surface: terminalPanel,
    surfaceContainerHighest: terminalSurface,
    onSurface: terminalText,
    onSurfaceVariant: terminalMuted,
    outlineVariant: terminalLine,
    error: terminalRed,
  ),
  scaffoldBackgroundColor: terminalBackground,
  dialogTheme: const DialogThemeData(backgroundColor: terminalSurface),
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
