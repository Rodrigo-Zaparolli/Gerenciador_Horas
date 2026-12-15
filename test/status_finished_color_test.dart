import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'package:gerenciador_horas/core/theme/cores_app.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  tearDown(() => AppAppearance.instance.value = AppVisualTheme.light);

  for (final theme in AppVisualTheme.values) {
    test('TRAB_FIM tem cor propria, diferente de TRAB, em $theme', () {
      AppAppearance.instance.value = theme;
      expect(CoresDashboard.statusFinalizado,
          isNot(CoresDashboard.statusTrabalhando));
    });
    test('TRAB_FIM tem contraste minimo de 4:1 sobre a linha de etapa em $theme',
        () {
      AppAppearance.instance.value = theme;
      final row =
          Color.alphaBlend(CoresDashboard.tabelaLinhaEtapa, AppPalette.surface);
      expect(contrast(CoresDashboard.statusFinalizado, row),
          greaterThanOrEqualTo(4.0));
    });
  }
}
