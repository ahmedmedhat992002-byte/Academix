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
  static const double radiusCard = 22.0;
  static const double radiusModal = 28.0;
  static const double radiusInput = 16.0;
  static const double radiusButton = 16.0;
  static const double radiusPill = 999.0;
  static const double radiusBadge = 8.0;

  // Elevation Shadows
  static List<BoxShadow> cardShadow = [
    const BoxShadow(
      color: Color(0x147A5C2E), // warm soft shadow
      blurRadius: 20,
      offset: Offset(0, 6),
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

