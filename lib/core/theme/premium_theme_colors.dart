import 'package:flutter/material.dart';
import 'app_appearance.dart';
import 'arctic_ruby_colors.dart';
import 'prism_signature.dart';

/// Shared tokens; persisted IDs of existing themes remain unchanged.
Map<Color, Color>? premiumThemeColors(AppVisualTheme theme) =>
    _prismPalettes[theme.preference] ?? _palettes[theme];

final _prismPalettes = {
  for (final entry in PrismSignature.palettes.entries)
    entry.key: entry.value.legacyColors,
};

final _palettes = <AppVisualTheme, Map<Color, Color>>{
  AppVisualTheme.arcticRuby: {
    const Color(0xFFD5DFE9): ArcticRubyColors.background,
    const Color(0xFFE2E8EF): ArcticRubyColors.surface,
    const Color(0xFFD3DEE9): ArcticRubyColors.field,
    const Color(0xFFCBD7E3): ArcticRubyColors.tableHeader,
    const Color(0xFFDAE4EE): ArcticRubyColors.secondaryBackground,
    const Color(0xFFAFBFD0): ArcticRubyColors.border,
    const Color(0xFF096AB5): ArcticRubyColors.primary,
    const Color(0xFF08768C): ArcticRubyColors.primary,
    const Color(0xFF172B43): ArcticRubyColors.text,
    const Color(0xFF435970): ArcticRubyColors.readableSecondary,
    const Color(0xFF50647C): ArcticRubyColors.readableSecondary,
    const Color(0xFF087655): ArcticRubyColors.success,
    const Color(0xFF955500): ArcticRubyColors.warning,
    const Color(0xFFBE3038): ArcticRubyColors.danger,
  },
  AppVisualTheme.light: {
    const Color(0xFFD5DFE9): const Color(0xFFDFE9F7),
    const Color(0xFFE2E8EF): const Color(0xFFFFFFFF),
    const Color(0xFFD3DEE9): const Color(0xFFE6EFFC),
    const Color(0xFFCBD7E3): const Color(0xFFD4E4FB),
    const Color(0xFFDAE4EE): const Color(0xFFE5EEFB),
    const Color(0xFFAFBFD0): const Color(0xFF7396C7),
    const Color(0xFF096AB5): const Color(0xFF124DC5),
    const Color(0xFF08768C): const Color(0xFF124DC5),
    const Color(0xFF172B43): const Color(0xFF102A50),
    const Color(0xFF435970): const Color(0xFF385374),
    const Color(0xFF50647C): const Color(0xFF385374),
  },
  AppVisualTheme.arcticEmerald: {
    const Color(0xFFD5DFE9): const Color(0xFFEAF1EF),
    const Color(0xFFE2E8EF): const Color(0xFFFFFFFF),
    const Color(0xFFD3DEE9): const Color(0xFFF2F7F5),
    const Color(0xFFCBD7E3): const Color(0xFFE1ECE6),
    const Color(0xFFDAE4EE): const Color(0xFFE8F1ED),
    const Color(0xFFAFBFD0): const Color(0xFFC5D8D0),
    const Color(0xFF096AB5): const Color(0xFF087F61),
    const Color(0xFF08768C): const Color(0xFF087F61),
    const Color(0xFF172B43): const Color(0xFF203A32),
    const Color(0xFF435970): const Color(0xFF526E63),
    const Color(0xFF50647C): const Color(0xFF526E63),
  },
  AppVisualTheme.champagne: {
    const Color(0xFF0B1220): const Color(0xFF100E0B),
    const Color(0xFF152235): const Color(0xFF242019),
    const Color(0xFF101B2D): const Color(0xFF191610),
    const Color(0xFF203148): const Color(0xFF30291F),
    const Color(0xFF33465D): const Color(0xFF50432F),
    const Color(0xFF38BDF8): const Color(0xFFD6B77B),
    const Color(0xFF22D3EE): const Color(0xFFD6B77B),
    const Color(0xFFE8EFF7): const Color(0xFFF5EFE4),
    const Color(0xFFABBBD0): const Color(0xFFB8AA93),
    const Color(0xFF8FA4BC): const Color(0xFFB8AA93),
  },
};
