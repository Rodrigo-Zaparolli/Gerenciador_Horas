import 'package:flutter/material.dart';

/// Arctic Ruby presentation tokens only. No account or business state.
abstract final class ArcticRubyColors {
  static const background = Color(0xFFC8CED7);
  static const secondaryBackground = Color(0xFFBEC7D2);
  static const surface = Color(0xFFDDE1E6);
  static const alternateProjectRow = Color(0xFFCBD2DC);
  static const primary = Color(0xFF955064);
  static const metallic = Color(0xFFA15A70);
  static const hover = Color(0xFF7D4054);
  static const border = Color(0xFF9EAABA);
  static const text = Color(0xFF263142);
  static const secondary = Color(0xFF687588);
  // Body text on darker silver surfaces needs a stronger accessible tone.
  static const readableSecondary = Color(0xFF435166);
  static const selected = Color(0xFFDCCDD6);
  static const field = Color(0xFFD1D8E1);
  static const tableHeader = Color(0xFFBFC8D4);
  static const success = Color(0xFF187B61);
  static const positive = Color(0xFF16875D);
  static const warning = Color(0xFFA66B13);
  static const danger = Color(0xFFC62828);
  static const errorBackground = Color(0xFFFDE8E7);
  static const information = Color(0xFF376CC1);
  static const disabled = Color(0xFF9CA3AF);
  static const description =
      'Cinza acetinado e rubi suave metálico. Uma identidade executiva, sofisticada e exclusiva.';
  static const gradient = LinearGradient(
      colors: [metallic, primary, hover],
      stops: [0, .55, 1],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight);

  /// Disabled buttons keep the Material neutral state; only main actions glow.
  static ButtonStyle mainButton(ButtonStyle original) => original.copyWith(
      foregroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled)
              ? readableSecondary
              : Colors.white),
      backgroundBuilder: (context, states, child) {
        if (states.contains(WidgetState.disabled)) {
          return child ?? const SizedBox.shrink();
        }
        return DecoratedBox(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient:
                    states.contains(WidgetState.hovered) ? null : gradient,
                color: states.contains(WidgetState.hovered) ? hover : null),
            child: child);
      });
}
