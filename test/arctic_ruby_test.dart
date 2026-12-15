import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_background.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';
import 'package:gerenciador_horas/core/theme/arctic_ruby_colors.dart';

void main() {
  setUp(() => AppAppearance.instance.value = AppVisualTheme.arcticRuby);
  tearDown(() => AppAppearance.instance.value = AppVisualTheme.light);
  test('Ruby uses the supplied background and distinct semantic colors', () {
    expect(File(backgroundAsset(AppVisualTheme.arcticRuby)).existsSync(), isTrue);
    expect(AppVisualTheme.arcticRuby.mode, ThemeMode.light);
    expect(AppPalette.primary, ArcticRubyColors.primary);
    expect(AppPalette.surface, ArcticRubyColors.surface);
    expect(AppPalette.selected, ArcticRubyColors.selected);
    for (final foreground in [AppPalette.text, AppPalette.secondary]) {
      expect(AppPalette.contrast(foreground, ArcticRubyColors.alternateProjectRow),
          greaterThanOrEqualTo(4.5));
    }
    expect(AppPalette.information, ArcticRubyColors.information);
    for (final stop in ArcticRubyColors.gradient.colors) {
      expect(AppPalette.contrast(Colors.white, stop), greaterThanOrEqualTo(4.5));
    }
  });
  for (final size in [const Size(1366, 768), const Size(1920, 1080)]) {
    for (final scale in [1.0, 1.25]) {
      testWidgets('Ruby theme selector and modal at $size / $scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(theme: AppTheme.light,
          home: Scaffold(body: Builder(builder: (context) => Column(children: [
            const ThemeToggleButton(),
            FilledButton(onPressed: () => showDialog<void>(context: context,
              builder: (_) => const AlertDialog(title: Text('Arctic Ruby'),
                content: Text('Projeto selecionado'))), child: const Text('Open')),
          ])))));
        await tester.tap(find.byTooltip('Escolher tema'));
        await tester.pumpAndSettle();
        expect(find.text('Arctic Ruby'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(4, 400));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
