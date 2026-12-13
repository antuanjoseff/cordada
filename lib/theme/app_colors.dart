import 'package:flutter/material.dart';

/// Paleta centralitzada de Cordada (color central: morat).
/// Modificar aquests valors actualitza tota l'aplicació de cop.
abstract final class AppColors {
  // Color central morat + accent ambre daurat (la cordada)
  static const Color primary = Color(0xFF6A1B9A);
  static const Color primaryLight = Color(0xFF9C4DCC);
  static const Color primaryDark = Color(0xFF4A148C);
  static const Color secondary = Color(0xFFAB47BC);
  static const Color accent = Color(0xFFFFB300);
  static const Color accentDark = Color(0xFFFB8C00);

  // Superfícies
  static const Color surfaceLight = Color(0xFFFAF7FC);
  static const Color surfaceDark = Color(0xFF14101A);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF1F1929);

  // Semàntics (GPS, gravació, avisos)
  static const Color recordingActive = Color(0xFFE53935);
  static const Color recordingPaused = Color(0xFFFB8C00);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFFB8C00);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF00A8E8);
}

/// Espaiats i radis comuns reutilitzats a tota l'app.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}
