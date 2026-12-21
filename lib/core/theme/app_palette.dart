import 'package:flutter/material.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/di/injection_container.dart';

class AppPalette {
  final bool isNoir;
  final Color accent;
  final Color accentDeep;
  final Color onAccent;
  final Color accentSoft;
  final Color accentBorder;
  final Color background;
  final Color surface;
  final Color card;
  final Color elevated;
  final Color border;
  final Color logoStem;
  final Color logoLoop;
  final Color logoTextAccent;
  final Color focusBorder;

  const AppPalette({
    required this.isNoir,
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.accentSoft,
    required this.accentBorder,
    required this.background,
    required this.surface,
    required this.card,
    required this.elevated,
    required this.border,
    required this.logoStem,
    required this.logoLoop,
    required this.logoTextAccent,
    required this.focusBorder,
  });

  static const AppPalette netflix = AppPalette(
    isNoir: false,
    accent: Color(0xFFE50914),
    accentDeep: Color(0xFFB1060F),
    onAccent: Colors.white,
    accentSoft: Color(0x2AE50914),
    accentBorder: Color(0x99E50914),
    background: Color(0xFF0A0A0D),
    surface: Color(0xFF141414),
    card: Color(0xFF18181E),
    elevated: Color(0xFF262626),
    border: Colors.white12,
    logoStem: Color(0xFFB1060F),
    logoLoop: Color(0xFFE50914),
    logoTextAccent: Color(0xFFE50914),
    focusBorder: Color(0xFFE50914),
  );

  static const AppPalette noir = AppPalette(
    isNoir: true,
    accent: Colors.white,
    accentDeep: Color(0xFFD4D4D8),
    onAccent: Color(0xFF0B0B0D),
    accentSoft: Color(0xFF222226),
    accentBorder: Color(0x55FFFFFF),
    background: Color(0xFF0B0B0D),
    surface: Color(0xFF121215),
    card: Color(0xFF17171A),
    elevated: Color(0xFF222226),
    border: Color(0x18FFFFFF),
    logoStem: Color(0xFF1F2023),
    logoLoop: Color(0xFF2E3034),
    logoTextAccent: Color(0xFF9CA3AF),
    focusBorder: Colors.white,
  );

  static AppPalette get current {
    if (getIt.isRegistered<SettingsService>() &&
        getIt<SettingsService>().isNoirStyle) {
      return noir;
    }
    return netflix;
  }

  static AppPalette of(BuildContext context) => current;
}
