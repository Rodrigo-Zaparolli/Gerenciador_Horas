import 'package:flutter/material.dart';
import 'app_palette.dart';
import 'arctic_ruby_colors.dart';
import 'app_appearance.dart';
import 'luminous_decoration.dart';
import 'prism_signature.dart';

/// Shared presentation only; never changes data or action callbacks.
class AppVisuals {
  AppVisuals._();
  static bool get _platinum =>
      AppAppearance.instance.value == AppVisualTheme.light;
  static const cardRadius = 14.0;
  static const buttonRadius = 10.0;
  static const buttonHeight = 40.0;
  static const cardPadding = EdgeInsets.all(12);
  static Gradient? get signatureGradient =>
      AppPalette.prism != null ? PrismSignature.gradient : null;

  /// Gradient applies only to the filled mark; the empty track stays neutral.
  static Widget linearProgress(
      {required double value, double height = 6, Color? color}) {
    final indicator = LinearProgressIndicator(
        value: value,
        minHeight: height,
        color: color ?? AppPalette.primary,
        backgroundColor:
            AppPalette.prism == null ? AppPalette.surface : Colors.transparent);
    if (AppPalette.prism == null) return indicator;
    return ColoredBox(
        color: AppPalette.field,
        child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: PrismSignature.gradient.createShader,
            child: indicator));
  }

  static Color get violet {
    final palette = AppPalette.prism;
    if (palette != null) {
      return PrismSignature.readable(palette, palette.highlight);
    }
    return AppPalette.dark ? const Color(0xFFC18AFF) : const Color(0xFF7745AE);
  }

  static Color get edge =>
      AppPalette.prism?.border ??
      (AppPalette.dark
          ? AppPalette.accent.withValues(alpha: .72)
          : AppPalette.primary.withValues(alpha: _platinum ? .58 : .38));
  static BoxDecoration panel(
      {Color? accent,
      double radius = 16,
      bool prominent = false,
      bool waves = false}) {
    final color = accent ?? AppPalette.accent;
    final prism = AppPalette.prism;
    if (prism != null) {
      return BoxDecoration(
          color: prism.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: prism.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: prism.dark ? .14 : .05),
                blurRadius: 12,
                offset: const Offset(0, 3))
          ]);
    }
    if (AppPalette.isArcticRuby) {
      return BoxDecoration(
          color: ArcticRubyColors.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: ArcticRubyColors.border),
          boxShadow: [
            BoxShadow(
                color: ArcticRubyColors.text.withValues(alpha: .07),
                blurRadius: 12,
                offset: const Offset(0, 3))
          ]);
    }
    return LuminousDecoration(
      accent: color,
      waves: waves && AppPalette.dark,
      gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
                color.withValues(
                    alpha: AppPalette.dark ? .10 : (_platinum ? .065 : .045)),
                AppPalette.surface),
            AppPalette.field,
            Color.alphaBlend(
                color.withValues(
                    alpha: AppPalette.dark ? .06 : (_platinum ? .075 : .045)),
                AppPalette.background),
          ]),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
          color: accent == null
              ? edge
              : color.withValues(
                  alpha: AppPalette.dark ? .75 : (_platinum ? .65 : .45))),
      boxShadow: [
        BoxShadow(
            color: (_platinum ? AppPalette.primary : Colors.black).withValues(
                alpha: AppPalette.dark ? .16 : (_platinum ? .13 : .045)),
            blurRadius: 12,
            offset: const Offset(0, 4)),
        if (AppPalette.dark && prominent)
          BoxShadow(
              color: color.withValues(alpha: .45),
              blurRadius: 10,
              spreadRadius: .5),
      ],
    );
  }

  static BoxDecoration iconTile({Color? accent, double radius = 12}) {
    final color = accent ?? AppPalette.accent;
    return BoxDecoration(
      gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(
                alpha: AppPalette.dark ? .25 : (_platinum ? .22 : .15)),
            color.withValues(alpha: .045)
          ]),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: color.withValues(alpha: .35)),
      boxShadow: AppPalette.dark && AppPalette.prism == null
          ? [
              BoxShadow(
                  color: color.withValues(alpha: .22),
                  blurRadius: 10,
                  spreadRadius: 1)
            ]
          : null,
    );
  }

  static Color get divider => AppPalette.border.withValues(alpha: 0.55);
  static List<BoxShadow> get shadows => [
        BoxShadow(
          color: Colors.black.withValues(alpha: AppPalette.dark ? 0.14 : 0.045),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];
  static BoxDecoration get card => panel(radius: cardRadius);
}
