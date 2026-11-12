import 'package:flutter/material.dart';

class AppColors {
  // Main Primary: Yellow (Iconic Taxi Amber Gold) - Exact match to User App
  static const Color primaryYellow = Color(0xFFFFB300); // Iconic Taxi Amber Gold
  static const Color yellowDark = Color(0xFFFFA000); // Deep Taxi Yellow
  static const Color yellowLight = Color(0xFFFFF8E1); // Soft Warm Yellow Tint
  static const Color yellowAccent = Color(0xFFFFD54F);

  // Secondary Color: Red (Vibrant Crimson Red) - Exact match to User App
  static const Color secondaryRed = Color(0xFFD32F2F); // Vibrant Crimson Red
  static const Color secondaryRedDark = Color(0xFFB71C1C); // Deep Red
  static const Color secondaryRedLight = Color(0xFFFFEBEE); // Soft Red Tint

  // Driver App Specific Status Colors
  static const Color onlineGreen = Color(0xFF10B981); // Bright Emerald for Online Duty
  static const Color onlineGreenLight = Color(0xFFE8F5E9);
  static const Color offlineGrey = Color(0xFF6B7280); // Offline Duty
  static const Color offlineGreyLight = Color(0xFFF3F4F6);

  // Backward compatibility aliases
  static const Color primaryRed = secondaryRed;
  static const Color primaryRedDark = secondaryRedDark;
  static const Color primaryRedLight = secondaryRedLight;

  // Neutral Colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF7F8FA);
  static const Color cardBg = Color(0xFFFFFFFF);
  
  // Text Colors
  static const Color textPrimary = Color(0xFF1E2022);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // Borders and Dividers
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFEEEEEE);

  // Functional / Status
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  // Gradients
  static const LinearGradient yellowGradient = LinearGradient(
    colors: [Color(0xFFFFC107), Color(0xFFFF9800)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient yellowRedGradient = LinearGradient(
    colors: [primaryYellow, secondaryRed],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient redYellowGradient = LinearGradient(
    colors: [primaryYellow, secondaryRed],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient redGradient = LinearGradient(
    colors: [Color(0xFFE53935), Color(0xFFC62828)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient onlineGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient offlineGradient = LinearGradient(
    colors: [Color(0xFF9CA3AF), Color(0xFF4B5563)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
