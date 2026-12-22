import 'package:flutter/material.dart';

/// Antigravity Desktop-inspired color system mapped to Ledger.
class AppColors {
  AppColors._();

  // Antigravity Primary & Accents
  static const Color primary = Color(0xFF4F8FF7); // Antigravity Electric Blue
  static const Color primaryDark = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF7CB2FF);
  static const Color secondary = Color(0xFF6366F1); // Indigo accent
  static const Color accent = Color(0xFF22D3EE); // Cyan highlight
  static const Color homeGlow = Color(0xFF4F8FF7);

  // Semantic Status Tokens
  static const Color income = Color(0xFF22C55E); // Success green
  static const Color expense = Color(0xFFF43F5E); // Rose red
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color info = Color(0xFF60A5FA); // Link blue
  static const Color danger = Color(0xFFEF4444); // Error red

  // Antigravity Desktop Dark Palette
  static const Color darkBg = Color(0xFF0E1116); // Obsidian background
  static const Color darkSurface = Color(0xFF141820); // Sidebar / rail surface
  static const Color darkCard = Color(0xFF181D27); // Card surface
  static const Color darkBorder = Color(0xFF252C3B); // Hairline cardBorder
  static const Color darkTextPrimary = Color(0xFFECEFF4); // Foreground
  static const Color darkTextSecondary = Color(0xFF8B95A7); // Muted foreground

  // Antigravity Desktop Light Palette
  static const Color lightBg = Color(0xFFF7F9FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Category Color Palette
  static const List<String> categoryHexPalette = [
    '#4F8FF7', // Antigravity Blue
    '#22C55E', // Emerald
    '#06B6D4', // Cyan
    '#0EA5E9', // Sky
    '#6366F1', // Indigo
    '#8B5CF6', // Violet
    '#EC4899', // Pink
    '#F43F5E', // Rose
    '#EF4444', // Red
    '#F97316', // Orange
    '#EAB308', // Amber
    '#84CC16', // Lime
    '#64748B', // Slate
  ];

  static Color fromHex(String hex, {Color fallback = const Color(0xFF64748B)}) {
    try {
      final clean = hex.replaceFirst('#', '').trim();
      if (clean.length == 6) {
        return Color(int.parse('FF$clean', radix: 16));
      } else if (clean.length == 8) {
        return Color(int.parse(clean, radix: 16));
      }
    } catch (_) {}
    return fallback;
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
