import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  AppTypography();

  // Orbitron
  final TextStyle displayLarge = GoogleFonts.orbitron(
    fontSize: 36,
    fontWeight: FontWeight.w900,
    color: Colors.white,
    letterSpacing: 36 * 0.04,
  );

  final TextStyle displayMedium = GoogleFonts.orbitron(
    fontSize: 28,
    fontWeight: FontWeight.w900,
    color: Colors.white,
    letterSpacing: 28 * 0.08,
  );

  final TextStyle displaySmall = GoogleFonts.orbitron(
    fontSize: 22,
    fontWeight: FontWeight.w900,
    color: Colors.white,
  );

  final TextStyle headingMedium = GoogleFonts.orbitron(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );

  final TextStyle headingSmall = GoogleFonts.orbitron(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 14 * 0.14,
  );

  final TextStyle labelOrbitron = GoogleFonts.orbitron(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    letterSpacing: 11 * 0.10,
  );

  // Exo 2
  final TextStyle bodyLarge = GoogleFonts.exo2(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF94A3B8),
  );

  final TextStyle bodyMedium = GoogleFonts.exo2(
    fontSize: 13,
    fontWeight: FontWeight.w400,
  );

  final TextStyle bodySmall = GoogleFonts.exo2(
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );

  final TextStyle caption = GoogleFonts.exo2(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF475569),
  );

  final TextStyle captionTight = GoogleFonts.exo2(
    fontSize: 10,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF475569),
  );

  final TextStyle buttonText = GoogleFonts.exo2(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 16 * 0.04,
  );

  final TextStyle pillText = GoogleFonts.exo2(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF67E8F9),
  );
}
