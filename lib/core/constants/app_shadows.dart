import 'package:flutter/material.dart';

class AppShadows {
  const AppShadows();

  // primaryGlow: color: #7C3AED, opacity: 45%, blurRadius: 30
  final BoxShadow primaryGlow = const BoxShadow(
    color: Color(0x737C3AED),
    blurRadius: 30,
    spreadRadius: 0,
  );

  // accentGlow: color: #06B6D4, opacity: 50%, blurRadius: 22
  final BoxShadow accentGlow = const BoxShadow(
    color: Color(0x8006B6D4),
    blurRadius: 22,
    spreadRadius: 0,
  );

  // successGlow: color: #22C55E, opacity: 40%, blurRadius: 24
  final BoxShadow successGlow = const BoxShadow(
    color: Color(0x6622C55E),
    blurRadius: 24,
    spreadRadius: 0,
  );

  // errorGlow: color: #EF4444, opacity: 35%, blurRadius: 24
  final BoxShadow errorGlow = const BoxShadow(
    color: Color(0x59EF4444),
    blurRadius: 24,
    spreadRadius: 0,
  );

  // warningGlow: color: #F59E0B, opacity: 40%, blurRadius: 24
  final BoxShadow warningGlow = const BoxShadow(
    color: Color(0x66F59E0B),
    blurRadius: 24,
    spreadRadius: 0,
  );
}
