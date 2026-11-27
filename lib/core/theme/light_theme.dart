import 'package:flutter/material.dart';
import 'dark_theme.dart';

// The application is primarily a dark-themed experience.
// This light theme safely falls back to the dark theme values to prevent jarring UI breaks,
// without creating an unsupported light design system.
final ThemeData lightTheme = darkTheme.copyWith(
  brightness: Brightness.light, 
  // We explicitly keep the dark theme background and colors for now, 
  // ensuring the app remains usable if the system is in light mode.
);
