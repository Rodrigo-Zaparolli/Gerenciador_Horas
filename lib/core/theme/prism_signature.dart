import 'package:flutter/material.dart';

/// Prism tokens extend the existing appearance/palette services only.
abstract final class PrismSignature {
  static const purple = Color(0xFF6038E8);
  static const violet = Color(0xFFAD36FF);
  static const sapphire = Color(0xFF388EE8);
  static const cyan = Color(0xFF3DCBFF);
  static const vibrantBlue = Color(0xFF1A6CFF);
  static const softPlatinum = Color(0xFFF9F6F4);
  static const warmSilver = Color(0xFFE7DCD5);
  static const carbonBlack = Colors.black;
  static const gradient = LinearGradient(
    colors: [purple, violet, sapphire, cyan],
    stops: [0, .35, .70, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const palettes = <String, PrismPalette>{
    'prism_obsidian': PrismPalette(
        preference: 'prism_obsidian',
        dark: true,
        background: Color(0xFF080711),
        secondaryBackground: Color(0xFF0D0B1C),
        surface: Color(0xFF19162C),
        header: Color(0xFF141125),
        primary: purple,
        secondaryAccent: sapphire,
        highlight: violet,
        hover: Color(0xFF7954F0),
        border: Color(0xFF353052),
        text: Color(0xFFF4F1FF),
        secondaryText: Color(0xFFA9A3BD),
        selected: Color(0xFF30234E),
        field: Color(0xFF100E20),
        description:
            'Preto profundo, tecnologia premium e ilumina\u00e7\u00e3o azul-violeta.'),
    'arctic_prism': PrismPalette(
        preference: 'arctic_prism',
        dark: false,
        background: Color(0xFFF8FAFF),
        secondaryBackground: Color(0xFFDDE3F3),
        surface: Colors.white,
        header: Color(0xFFF8FAFF),
        primary: purple,
        secondaryAccent: sapphire,
        highlight: violet,
        hover: Color(0xFF4D28C7),
        border: Color(0xFFCDD5E5),
        text: Color(0xFF263142),
        secondaryText: Color(0xFF64748B),
        selected: Color(0xFFEDE8FC),
        field: Color(0xFFF2F5FA),
        description:
            'Branco polar, prata acetinada e detalhes tecnol\u00f3gicos.'),
  };

  static PrismPalette? fromPreference(String preference) =>
      palettes[preference];
  static final _readable = <String, Color>{};

  /// Brand colors remain exact; foreground variants meet WCAG AA on surfaces.
  static Color readable(PrismPalette palette, Color color) =>
      _readable.putIfAbsent('${palette.preference}/${color.toARGB32()}', () {
        final backgrounds = [
          palette.background,
          palette.secondaryBackground,
          palette.surface,
          palette.header,
          palette.field,
          palette.selected
        ];
        bool passes(Color foreground) => backgrounds.every((background) {
              final a = foreground.computeLuminance(),
                  b = background.computeLuminance();
              return ((a > b ? a : b) + .05) / ((a > b ? b : a) + .05) >= 4.5;
            });
        final target = palette.dark ? Colors.white : Colors.black;
        for (var i = 0; i <= 100; i++) {
          final candidate = Color.lerp(color, target, i / 100)!;
          if (passes(candidate)) {
            return candidate;
          }
        }
        return target;
      });
}

class PrismPalette {
  const PrismPalette(
      {required this.preference,
      required this.dark,
      required this.background,
      required this.secondaryBackground,
      required this.surface,
      required this.header,
      required this.primary,
      required this.secondaryAccent,
      required this.highlight,
      required this.hover,
      required this.border,
      required this.text,
      required this.secondaryText,
      required this.selected,
      required this.field,
      required this.description});
  final String preference, description;
  final bool dark;
  final Color background,
      secondaryBackground,
      surface,
      header,
      primary,
      secondaryAccent,
      highlight,
      hover,
      border,
      text,
      secondaryText,
      selected,
      field;
  Color get buttonPrimary => PrismSignature.purple;
  Color get readablePrimary => PrismSignature.readable(this, primary);
  Color get readableSecondary => PrismSignature.readable(this, secondaryText);
  Color get readableAccent => PrismSignature.readable(this, secondaryAccent);
  Color get information =>
      PrismSignature.readable(this, PrismSignature.sapphire);
  String get backgroundAsset => 'assets/backgrounds/theme_$preference.webp';
  List<Color> get swatches => [primary, secondaryAccent, highlight];

  /// Both legacy brightness token sets flow through the existing resolver.
  Map<Color, Color> get legacyColors => {
        const Color(0xFFD5DFE9): background,
        const Color(0xFF0B1220): background,
        const Color(0xFFE2E8EF): surface,
        const Color(0xFF152235): surface,
        const Color(0xFFD3DEE9): field,
        const Color(0xFF101B2D): field,
        const Color(0xFFCBD7E3): header,
        const Color(0xFFDAE4EE): secondaryBackground,
        const Color(0xFF203148): secondaryBackground,
        const Color(0xFFAFBFD0): border,
        const Color(0xFF33465D): border,
        const Color(0xFF096AB5): readablePrimary,
        const Color(0xFF38BDF8): readablePrimary,
        const Color(0xFF08768C): readableAccent,
        const Color(0xFF22D3EE): readableAccent,
        const Color(0xFF172B43): text,
        const Color(0xFFE8EFF7): text,
        const Color(0xFF435970): readableSecondary,
        const Color(0xFFABBBD0): readableSecondary,
        const Color(0xFF50647C): readableSecondary,
        const Color(0xFF8FA4BC): readableSecondary,
      };
}
