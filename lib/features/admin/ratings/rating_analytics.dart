import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../widgets/admin_panel.dart';
import 'rating_repository.dart';
import 'rating_labels.dart';

class RatingAnalytics extends StatelessWidget {
  const RatingAnalytics({super.key, required this.summary});
  final RatingSummary summary;
  @override
  Widget build(BuildContext context) {
    final scores = summary.means.entries.where((e) => e.value != null).toList()
      ..sort((a, b) => b.value!.compareTo(a.value!));
    final bars = AdminPanel(
        title: 'Distribuição das notas',
        icon: Icons.bar_chart,
        child: Column(children: [
          for (var n = 5; n >= 1; n--)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(children: [
                  SizedBox(width: 36, child: Text('$n ★')),
                  Expanded(
                      child: LinearProgressIndicator(
                          minHeight: 8,
                          value: summary.count == 0
                              ? 0
                              : (summary.distribution[n] ?? 0) /
                                  summary.count)),
                  const SizedBox(width: 12),
                  Text('${summary.distribution[n] ?? 0}')
                ]))
        ]));
    final criteria = AdminPanel(
        title: 'Critérios de satisfação',
        child: summary.count == 0
            ? const SizedBox(
                height: 220,
                child: Center(
                    child: Text('Ainda não há avaliações neste recorte.')))
            : SizedBox(
                height: 220,
                child: RadarChart(RadarChartData(
                    radarShape: RadarShape.polygon,
                    tickCount: 5,
                    ticksTextStyle: const TextStyle(fontSize: 9),
                    titleTextStyle: const TextStyle(fontSize: 10),
                    getTitle: (i, angle) => RadarChartTitle(
                            text: const [
                          'Geral',
                          'Uso',
                          'Design',
                          'Desempenho',
                          'Funções',
                          'Estabilidade',
                          'Confiança'
                        ][i]),
                    dataSets: [
                      RadarDataSet(
                          borderColor: Theme.of(context).colorScheme.primary,
                          fillColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: .2),
                          dataEntries: [
                            for (final key in ratingLabels.keys)
                              RadarEntry(value: summary.means[key] ?? 0)
                          ]),
                      RadarDataSet(
                          borderColor: Colors.transparent,
                          fillColor: Colors.transparent,
                          entryRadius: 0,
                          dataEntries: [
                            for (final _ in ratingLabels.keys)
                              const RadarEntry(value: 5)
                          ])
                    ]))));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 800
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: bars),
                  const SizedBox(width: 14),
                  Expanded(child: criteria)
                ])
              : Column(children: [bars, const SizedBox(height: 14), criteria])),
      const SizedBox(height: 12),
      if (scores.isNotEmpty)
        Wrap(spacing: 12, runSpacing: 8, children: [
          Chip(
              avatar: const Icon(Icons.thumb_up_outlined),
              label: Text(
                  'Destaque: ${ratingLabels[scores.first.key]} · ${scores.first.value!.toStringAsFixed(1)}')),
          Chip(
              avatar: const Icon(Icons.trending_up),
              label: Text(
                  'Oportunidade: ${ratingLabels[scores.last.key]} · ${scores.last.value!.toStringAsFixed(1)}'))
        ]),
    ]);
  }
}
