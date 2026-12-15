import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/admin_experience.dart';

/// Each point is a real immutable revision, never a reconstructed historic
/// global average from the current responses.
class RatingEvolution extends StatelessWidget {
  const RatingEvolution({super.key, required this.ratings});
  final List<SystemRating> ratings;
  @override
  Widget build(BuildContext context) {
    final ordered = ratings.toList()
      ..sort((a, b) => a.revision.compareTo(b.revision));
    if (ordered.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Evolução individual · revisões carregadas'),
      const SizedBox(height: 12),
      SizedBox(
          height: 140,
          child: LineChart(LineChartData(
            minY: 1,
            maxY: 5,
            minX: 0,
            maxX: ordered.length > 1 ? ordered.length - 1.0 : 1,
            lineTouchData: const LineTouchData(enabled: false),
            titlesData: const FlTitlesData(show: false),
            gridData: const FlGridData(horizontalInterval: 1),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < ordered.length; i++)
                    FlSpot(
                        i.toDouble(), ordered[i].scores['overall']!.toDouble())
                ],
                color: Theme.of(context).colorScheme.primary,
                isCurved: false,
                dotData: const FlDotData(show: true),
              )
            ],
          ))),
      Text(
          'Notas de 1 a 5 · revisão ${ordered.first.revision} até ${ordered.last.revision}'),
    ]);
  }
}
