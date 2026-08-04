import 'package:flutter/material.dart';

/// 契约兽主题色 Token（明 / 暗共用语义名）
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.header,
    required this.textPrimary,
    required this.textMuted,
    required this.textOnHeader,
    required this.accentSeal,
    required this.accentClass,
    required this.borderRule,
    required this.stampSafe,
    required this.stampWatch,
    required this.stampArchived,
  });

  final Color canvas;
  final Color surface;
  final Color header;
  final Color textPrimary;
  final Color textMuted;
  final Color textOnHeader;
  final Color accentSeal;
  final Color accentClass;
  final Color borderRule;
  final Color stampSafe;
  final Color stampWatch;
  final Color stampArchived;

  static const light = AppColors(
    canvas: Color(0xFFF3EDE2),
    surface: Color(0xFFFAF6EF),
    header: Color(0xFF2B2622),
    textPrimary: Color(0xFF1F1A16),
    textMuted: Color(0xFF6B635A),
    textOnHeader: Color(0xFFF3EDE2),
    accentSeal: Color(0xFFA33B2B),
    accentClass: Color(0xFF2F5D50),
    borderRule: Color(0xFFC9BDB0),
    stampSafe: Color(0xFF2F5D50),
    stampWatch: Color(0xFFB07D2A),
    stampArchived: Color(0xFF7A736C),
  );

  static const dark = AppColors(
    canvas: Color(0xFF1A1612),
    surface: Color(0xFF26211C),
    header: Color(0xFF0F0D0B),
    textPrimary: Color(0xFFE8E0D4),
    textMuted: Color(0xFF9A9084),
    textOnHeader: Color(0xFFE8E0D4),
    accentSeal: Color(0xFFC45A48),
    accentClass: Color(0xFF4A8A78),
    borderRule: Color(0xFF3D3530),
    stampSafe: Color(0xFF4A8A78),
    stampWatch: Color(0xFFC9A05A),
    stampArchived: Color(0xFF8A8278),
  );

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surface,
    Color? header,
    Color? textPrimary,
    Color? textMuted,
    Color? textOnHeader,
    Color? accentSeal,
    Color? accentClass,
    Color? borderRule,
    Color? stampSafe,
    Color? stampWatch,
    Color? stampArchived,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      header: header ?? this.header,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      textOnHeader: textOnHeader ?? this.textOnHeader,
      accentSeal: accentSeal ?? this.accentSeal,
      accentClass: accentClass ?? this.accentClass,
      borderRule: borderRule ?? this.borderRule,
      stampSafe: stampSafe ?? this.stampSafe,
      stampWatch: stampWatch ?? this.stampWatch,
      stampArchived: stampArchived ?? this.stampArchived,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      header: Color.lerp(header, other.header, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textOnHeader: Color.lerp(textOnHeader, other.textOnHeader, t)!,
      accentSeal: Color.lerp(accentSeal, other.accentSeal, t)!,
      accentClass: Color.lerp(accentClass, other.accentClass, t)!,
      borderRule: Color.lerp(borderRule, other.borderRule, t)!,
      stampSafe: Color.lerp(stampSafe, other.stampSafe, t)!,
      stampWatch: Color.lerp(stampWatch, other.stampWatch, t)!,
      stampArchived: Color.lerp(stampArchived, other.stampArchived, t)!,
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
