import 'package:flutter/material.dart';

class AppColors {
  // Common Colors
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color success = Color(0xFF10B981);
  static const Color info = Color(0xFF3B82F6);

  // Light Theme Colors
  static const Color lightPrimary = Color(0xFF6366F1); // Indigo
  static const Color lightSecondary = Color(0xFF0D9488); // Teal
  static const Color lightBackground = Color(0xFFF8FAFC); // Slate-50
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9); // Slate-100
  static const Color lightTextPrimary = Color(0xFF0F172A); // Slate-900
  static const Color lightTextSecondary = Color(0xFF64748B); // Slate-500
  static const Color lightBorder = Color(0xFFE2E8F0); // Slate-200

  // Dark Theme Colors
  static const Color darkPrimary = Color(0xFF818CF8); // Indigo-400
  static const Color darkSecondary = Color(0xFF2DD4BF); // Teal-400
  static const Color darkBackground = Color(0xFF0B0F19); // Rich Obsidian/Deep Space
  static const Color darkSurface = Color(0xFF151D30); // Slate Blue Card
  static const Color darkSurfaceVariant = Color(0xFF1E293B); // Slate-800
  static const Color darkTextPrimary = Color(0xFFF8FAFC); // Slate-50
  static const Color darkTextSecondary = Color(0xFF94A3B8); // Slate-400
  static const Color darkBorder = Color(0xFF1E293B); // Slate-800

  // Premium Gradients
  static const List<Color> primaryGradient = [
    Color(0xFF6366F1), // Indigo
    Color(0xFF4F46E5), // Deep Indigo
  ];

  static const List<Color> accentGradient = [
    Color(0xFF06B6D4), // Cyan
    Color(0xFF0D9488), // Teal
  ];

  static const List<Color> darkPrimaryGradient = [
    Color(0xFF818CF8), // Indigo-400
    Color(0xFF6366F1), // Indigo-500
  ];

  static const List<Color> darkAccentGradient = [
    Color(0xFF2DD4BF), // Teal-400
    Color(0xFF0D9488), // Teal-600
  ];

  static const List<Color> goldGradient = [
    Color(0xFFFBBF24), // Amber-400
    Color(0xFFD97706), // Amber-600
  ];

  static const List<Color> healthHighGradient = [
    Color(0xFF34D399), // Emerald-400
    Color(0xFF059669), // Emerald-600
  ];

  static const List<Color> healthLowGradient = [
    Color(0xFFF87171), // Red-400
    Color(0xFFDC2626), // Red-600
  ];

  static const List<Color> cardGradient1 = [
    Color(0xFF4F46E5), // Deep Indigo
    Color(0xFF06B6D4), // Cyan
  ];

  static const List<Color> cardGradient2 = [
    Color(0xFFEC4899), // Pink
    Color(0xFF8B5CF6), // Purple
  ];

  static const List<Color> cardGradient3 = [
    Color(0xFFF59E0B), // Amber
    Color(0xFFEF4444), // Red
  ];
}
