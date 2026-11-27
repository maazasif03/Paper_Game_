import 'package:flutter/material.dart';

class AppGradients {
  const AppGradients();

  // primaryGradient: #7C3AED → #2563EB, angle: 135°
  final LinearGradient primary = const LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF2563EB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // accentGradient: #7C3AED → #06B6D4, angle: 90°
  final LinearGradient accent = const LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // backgroundGradient: #020712 → #07031A, angle: 160°
  final LinearGradient background = const LinearGradient(
    colors: [Color(0xFF020712), Color(0xFF07031A)],
    begin: Alignment(-0.5, -1.0),
    end: Alignment(0.5, 1.0), // Approximation of 160 degrees
  );

  // winGradient: #0D1A12 → #0A1F10, angle: 160°
  final LinearGradient win = const LinearGradient(
    colors: [Color(0xFF0D1A12), Color(0xFF0A1F10)],
    begin: Alignment(-0.5, -1.0),
    end: Alignment(0.5, 1.0),
  );

  // loseGradient: #1A0D0D → #1F0A0A, angle: 160°
  final LinearGradient lose = const LinearGradient(
    colors: [Color(0xFF1A0D0D), Color(0xFF1F0A0A)],
    begin: Alignment(-0.5, -1.0),
    end: Alignment(0.5, 1.0),
  );

  // drawGradient: #1A180D → #1F1A0A, angle: 160°
  final LinearGradient draw = const LinearGradient(
    colors: [Color(0xFF1A180D), Color(0xFF1F1A0A)],
    begin: Alignment(-0.5, -1.0),
    end: Alignment(0.5, 1.0),
  );
}
