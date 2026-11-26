import 'package:flutter/material.dart';

/// Design tokens extracted directly from Acadmix design specification
/// and Figma frames for Acadmix AI.
class AppColors {
  AppColors._();

  // Primary Brand Colors
  static const Color primaryRoyalBlue = Color(0xFF1E3A8A); // #1E3A8A
  static const Color primaryDark = Color(0xFF172554);      // #172554
  static const Color primaryNavyDeep = Color(0xFF0F1E4A);  // #0F1E4A
  static const Color primaryBlueLight = Color(0xFF2563EB); // #2563EB

  // Accent Teal & Emerald (Positive Metrics & Match Tags)
  static const Color accentTeal = Color(0xFF0D9488);       // #0D9488
  static const Color accentTealDark = Color(0xFF0F766E);   // #0F766E
  static const Color accentTealLight = Color(0xFFCCFBF1);  // #CCFBF1
  static const Color accentTealBorder = Color(0xFF99F6E4); // #99F6E4
  static const Color emeraldGreen = Color(0xFF10B981);     // #10B981
  static const Color emeraldGreenLight = Color(0xFFD1FAE5);// #D1FAE5

  // AI & Brand Highlights
  static const Color aiGreen = Color(0xFF00A86B);          // Acadmix AI badge green
  static const Color aiDotGold = Color(0xFFEAB308);        // AI notification yellow dot
  static const Color cyanAccent = Color(0xFF06B6D4);       // Cyan accents in badges
  static const Color cyanLight = Color(0xFFE0F2FE);

  // Difficulty & Track Tags (Purple / Violet)
  static const Color purpleTag = Color(0xFF7C3AED);
  static const Color purpleTagBg = Color(0xFFF3E8FF);

  // Warning & Booster Colors (Amber / Gold)
  static const Color warningAmber = Color(0xFFF59E0B);     // #F59E0B
  static const Color warningAmberLight = Color(0xFFFEF3C7);// #FEF3C7
  static const Color warningAmberBorder = Color(0xFFFDE68A);

  // Destructive / Error
  static const Color destructiveRed = Color(0xFFEF4444);   // #EF4444
  static const Color destructiveRedLight = Color(0xFFFEE2E2);

  // Background & Surface
  static const Color scaffoldBackground = Color(0xFFF8FAFC); // #F8FAFC
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFF1F5F9);
  static const Color borderSubtle = Color(0xFFE2E8F0);     // #E2E8F0
  static const Color borderCard = Color(0xFFCBD5E1);

  // Text Colors
  static const Color textMain = Color(0xFF0F172A);         // #0F172A
  static const Color textMuted = Color(0xFF64748B);        // #64748B
  static const Color textLight = Color(0xFF94A3B8);        // #94A3B8

  // Dark Card Backgrounds (e.g. AI Curricular Card, Student ID Card)
  static const Color idCardBackground = Color(0xFF0F255C);
  static const Color darkBannerBackground = Color(0xFF132A63);
}

