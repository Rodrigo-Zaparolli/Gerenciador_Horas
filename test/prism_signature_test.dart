import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_background.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';
import 'package:gerenciador_horas/core/theme/prism_signature.dart';
import 'package:gerenciador_horas/data/services/user_cache.dart';
import 'package:gerenciador_horas/shared/widgets/cabecalho.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/dashboard_alerts_modal.dart';

const themes = [AppVisualTheme.prismObsidian, AppVisualTheme.arcticPrism];

void main() {
  tearDown(() {
    AppAppearance.instance.value = AppVisualTheme.light;
    UserCache().limparCache();
  });
  testWidgets('both supplied backgrounds are included in the asset bundle',
      (tester) async {
    for (final theme in themes) {
      final data = await rootBundle.load(backgroundAsset(theme));
      expect(data.lengthInBytes, greaterThan(0));
    }
  });
  test('exact brand tokens, source backgrounds and readable state colors', () {
    expect(PrismSignature.gradient.stops, [0, .35, .70, 1]);
    expect(PrismSignature.gradient.colors, [
      const Color(0xFF6038E8),
      const Color(0xFFAD36FF),
      const Color(0xFF388EE8),
      const Color(0xFF3DCBFF)
    ]);
    for (final theme in themes) {
      AppAppearance.instance.value = theme;
      final palette = AppPalette.prism!;
      expect(theme.mode == ThemeMode.dark, palette.dark);
      expect(File(backgroundAsset(theme)).existsSync(), isTrue);
      expect(AppPalette.surface, palette.surface);
      expect(AppPalette.header, palette.header);
      expect(AppPalette.selected, palette.selected);
      final material = palette.dark ? AppTheme.dark : AppTheme.light;
      expect(material.appBarTheme.backgroundColor, palette.header);
      expect(material.colorScheme.error, AppPalette.danger);
      for (final background in [
        palette.surface,
        palette.header,
        palette.field,
        palette.background,
        palette.secondaryBackground,
        palette.selected
      ]) {
        for (final foreground in [
          palette.text,
          palette.readableSecondary,
          palette.readablePrimary,
          palette.readableAccent,
          palette.information
        ]) {
          expect(AppPalette.contrast(foreground, background),
              greaterThanOrEqualTo(4.5),
              reason: '${theme.preference}: foreground must remain legible');
        }
      }
      final style = material.filledButtonTheme.style!;
      for (final states in [
        <WidgetState>{},
        {WidgetState.hovered},
        {WidgetState.disabled}
      ]) {
        final background = style.backgroundColor!.resolve(states)!;
        final foreground = style.foregroundColor!.resolve(states)!;
        expect(AppPalette.contrast(foreground, background),
            greaterThanOrEqualTo(4.5));
      }
      expect(style.backgroundColor!.resolve({}), PrismSignature.purple);
      expect(AppPalette.success.g, greaterThan(AppPalette.success.r));
      expect(AppPalette.danger.r, greaterThan(AppPalette.danger.g));
      expect(AppPalette.information.b, greaterThan(AppPalette.information.r));
    }
  });
  for (final theme in themes) {
    testWidgets('Prism alert surface and action contrast: ${theme.preference}', (tester) async {
      AppAppearance.instance.value = theme;
      tester.view.physicalSize = const Size(1366,768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(theme: AppPalette.dark ? AppTheme.dark : AppTheme.light,
        home: const Scaffold(body: DashboardAlertsModal(deadlines: [], updates: []))));
      await tester.pumpAndSettle();
      expect(tester.widget<Dialog>(find.byType(Dialog)).backgroundColor, AppPalette.surface);
      final button = tester.widget<FilledButton>(find.ancestor(of: find.text('Entendi'), matching: find.byType(FilledButton)));
      final foreground = button.style!.foregroundColor!.resolve({})!;
      final background = button.style!.backgroundColor!.resolve({})!;
      expect(AppPalette.contrast(foreground, background), greaterThanOrEqualTo(4.5));
      expect(tester.takeException(), isNull);
    });
    for (final size in [
      const Size(1280, 720),
      const Size(1366, 768),
      const Size(1440, 900),
      const Size(1920, 1080),
      const Size(2560, 1440),
      const Size(3840, 2160)
    ]) {
      for (final scale in [1.0, 1.25, 1.5]) {
        testWidgets(
            '${theme.preference} header, picker and modal at $size / $scale',
            (tester) async {
          AppAppearance.instance.value = theme;
          UserCache()
            ..carregado = true
            ..userName = 'Consultor';
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = scale;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(ValueListenableBuilder<AppVisualTheme>(
              valueListenable: AppAppearance.instance,
              builder: (context, mode, child) => MaterialApp(
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: mode.mode,
                  themeAnimationDuration: Duration.zero,
                  builder: (context, child) => AppearanceScope(
                      controller: AppAppearance.instance, child: child!),
                  home: Scaffold(
                      appBar: Cabecalho(
                          selectedIndex: 0,
                          onSelectTab: (_) {},
                          searchQuery: '',
                          onSearchChanged: (_) {},
                          userName: 'Consultor'),
                      body: Builder(
                          builder: (context) => AppBackground(
                                  child: ListView(
                                      padding: const EdgeInsets.all(16),
                                      children: [
                                    Card(
                                        child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text('Projetos e trabalhos',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleLarge),
                                                  const SizedBox(height: 12),
                                                  const TextField(
                                                      decoration: InputDecoration(
                                                          labelText:
                                                              'Coment\u00e1rio')),
                                                  const SizedBox(height: 12),
                                                  FilledButton(
                                                      onPressed: () => showDialog<
                                                              void>(
                                                          context: context,
                                                          builder: (_) =>
                                                              const AlertDialog(
                                                                  title: Text(
                                                                      'Conferir projeto'),
                                                                  content: Text(
                                                                      'Datas, horas e etapas'))),
                                                      child: const Text(
                                                          'Conferir projeto')),
                                                ]))),
                                  ])))))));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip('Escolher tema'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(theme.label));
          await tester.pumpAndSettle();
          await tester.tap(find.text(theme.label));
          await tester.pumpAndSettle();
          expect(AppAppearance.instance.value, theme);
          await tester.tap(find.text('Conferir projeto'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
