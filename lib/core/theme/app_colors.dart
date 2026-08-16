import 'package:flutter/material.dart';

/// Curated color palette for BreakdownMap.
///
/// HSL-tuned values for a premium dark-mode-first design. Each hazard type
/// has a dedicated color that remains distinct at both full and reduced opacity.
class AppColors {
  AppColors._();

  // ── Surface hierarchy (dark mode) ──────────
  static const Color background = Color(0xFF0D0F14);
  static const Color surface = Color(0xFF151821);
  static const Color surfaceElevated = Color(0xFF1C2030);
  static const Color surfaceOverlay = Color(0xFF232840);
  static const Color divider = Color(0xFF2A2F45);

  // ── Text ────────────────────────────────────
  static const Color textPrimary = Color(0xFFF0F0F5);
  static const Color textSecondary = Color(0xFF9498B0);
  static const Color textMuted = Color(0xFF5C6080);

  // ── Brand accent ────────────────────────────
  static const Color accent = Color(0xFF6C5CE7);
  static const Color accentLight = Color(0xFF8B7CF8);
  static const Color accentSoft = Color(0x336C5CE7);

  // ── Hazard-specific colors ─────────────────
  static const Color pothole = Color(0xFFFFA726);       // warm amber
  static const Color potholeOverlay = Color(0x40FFA726);
  static const Color debris = Color(0xFFEF5350);         // vivid red
  static const Color debrisOverlay = Color(0x40EF5350);
  static const Color breakdown = Color(0xFFFF7043);      // deep orange
  static const Color breakdownOverlay = Color(0x40FF7043);
  static const Color flooding = Color(0xFF42A5F5);       // sky blue
  static const Color floodingOverlay = Color(0x4042A5F5);
  static const Color roughShoulder = Color(0xFF78909C);  // blue-grey
  static const Color roughShoulderOverlay = Color(0x4078909C);

  // ── Semantic ────────────────────────────────
  static const Color success = Color(0xFF66BB6A);
  static const Color warning = Color(0xFFFFCA28);
  static const Color error = Color(0xFFEF5350);
  static const Color info = Color(0xFF42A5F5);

  // ── Gradients ───────────────────────────────
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C5CE7), Color(0xFF00B4D8)],
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1C2030), Color(0xFF0D0F14)],
  );

  static const LinearGradient alertGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFEF5350), Color(0xFFFF7043)],
  );
}
