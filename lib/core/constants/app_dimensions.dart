import 'package:flutter/material.dart';

/// Layout metrics, radius tokens, and spacing constants
class AppDimensions {
  AppDimensions._();

  // Spacing & Margins
  static const double screenMarginHorizontal = 18.0;
  static const double verticalSpacing = 14.0;
  static const double cardPadding = 16.0;
  static const double compactPadding = 12.0;

  // Corner Radii
  static const double radiusCard = 16.0;
  static const double radiusModal = 28.0;
  static const double radiusInput = 12.0;
  static const double radiusButton = 12.0;
  static const double radiusPill = 999.0;
  static const double radiusBadge = 8.0;

  // Elevation Shadows
  static List<BoxShadow> cardShadow = [
    const BoxShadow(
      color: Color(0x0F0F172A), // rgba(15, 23, 42, 0.06)
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  static List<BoxShadow> modalShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.35),
      blurRadius: 24,
      offset: const Offset(0, -6),
    ),
  ];
}

