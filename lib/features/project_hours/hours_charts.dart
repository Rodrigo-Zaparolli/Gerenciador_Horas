import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';
import '../../domain/models/work_duration.dart';
import 'hours_data.dart';

class HoursPanel extends StatelessWidget {
  const HoursPanel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
      padding: padding, decoration: AppVisuals.panel(radius: 16), child: child);
}

class HoursCharts extends StatelessWidget {
  const HoursCharts(
      {super.key,
      required this.rows,
      required this.bucket,
      required this.onBucket});
  final List<HoursRow> rows;
  final String bucket;
  final ValueChanged<String> onBucket;

  @override
  Widget build(BuildContext context) {
    final totals = HoursTotals(rows);
    final actual = totals.actual;
    final planned = totals.planned;
    final remaining = planned > actual ? planned - actual : 0;
    final color = actual > planned ? AppPalette.danger : AppPalette.success;
    final chart = <DateTime, int>{};
    for (final row in rows) {
      for (final log in row.logs) {
        var day = DateTime(
            log.date.year, log.date.month, bucket == 'Mês' ? 1 : log.date.day);
        if (bucket == 'Semana') {
          day = day.subtract(Duration(days: day.weekday - 1));
        }
        chart.update(day, (v) => v + WorkDuration.minutes(log),
            ifAbsent: () => WorkDuration.minutes(log));
      }
    }
    final days = chart.keys.toList()..sort();
    var running = 0;
    final points = [
      for (var i = 0; i < days.length; i++)
        FlSpot(i.toDouble(), (running += chart[days[i]]!) / 60)
    ];
    Widget legend(Color color, String label) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 9, color: color),
          const SizedBox(width: 6),
          Flexible(
              child: Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11)))
        ]);
    final donut = HoursPanel(
        child: Row(children: [
      SizedBox(
          width: 142,
          height: 146,
          child: Stack(alignment: Alignment.center, children: [
            PieChart(PieChartData(
                centerSpaceRadius: 50,
                sectionsSpace: 3,
                pieTouchData: PieTouchData(enabled: true),
                sections: [
                  PieChartSectionData(
                      value:
                          actual == 0 && remaining == 0 ? 1 : actual.toDouble(),
                      color: actual == 0 && remaining == 0
                          ? AppPalette.border
                          : color,
                      radius: 17,
                      showTitle: false),
                  if (remaining > 0)
                    PieChartSectionData(
                        value: remaining.toDouble(),
                        color: AppPalette.warning,
                        radius: 17,
                        showTitle: false)
                ])),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  totals.ratio == null
                      ? '—'
                      : '${(totals.ratio! * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: color)),
              const Text('Consumido', style: TextStyle(fontSize: 10))
            ])
          ])),
      const SizedBox(width: 14),
      Expanded(
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            legend(color, 'Realizadas'),
            Text(WorkDuration.format(actual),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            legend(AppPalette.warning, 'Saldo líquido'),
            Text(WorkDuration.format(totals.balance)),
            const SizedBox(height: 10),
            legend(AppPalette.accent, 'Planejamento total'),
            Text(WorkDuration.format(planned))
          ]))
    ]));
    final evolution = HoursPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(
            child: Text('Evolução de horas · acumulado',
                style: TextStyle(fontWeight: FontWeight.bold))),
        DropdownButton<String>(
            value: bucket,
            isDense: true,
            items: [
              for (final v in ['Dia', 'Semana', 'Mês'])
                DropdownMenuItem(value: v, child: Text(v))
            ],
            onChanged: (v) {
              if (v != null) onBucket(v);
            })
      ]),
      const SizedBox(height: 12),
      Expanded(
          child: days.isEmpty
              ? const Center(child: Text('Nenhum lançamento neste filtro.'))
              : LineChart(LineChartData(
                  minX: 0,
                  maxX: points.length <= 1 ? 1 : (points.length - 1).toDouble(),
                  minY: 0,
                  lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (spots) => spots.map((spot) {
                                final d = days[
                                    spot.x.toInt().clamp(0, days.length - 1)];
                                return LineTooltipItem(
                                    '${d.day}/${d.month}/${d.year}\n${WorkDuration.format((spot.y * 60).round())}',
                                    TextStyle(color: AppPalette.text));
                              }).toList())),
                  gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                          color: AppPalette.border.withValues(alpha: .4),
                          strokeWidth: 1)),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 42,
                              getTitlesWidget: (v, meta) => Text(
                                  '${v.toInt()} h',
                                  style: TextStyle(
                                      fontSize: 9,
                                      color: AppPalette.secondary)))),
                      bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 23,
                              interval: days.length > 6
                                  ? (days.length / 6).ceilToDouble()
                                  : 1,
                              getTitlesWidget: (v, meta) {
                                final i = v.toInt();
                                return i < 0 || i >= days.length
                                    ? const SizedBox.shrink()
                                    : Text('${days[i].day}/${days[i].month}',
                                        style: const TextStyle(fontSize: 9));
                              }))),
                  lineBarsData: [
                      LineChartBarData(
                          spots: points,
                          color: AppPalette.accent,
                          barWidth: 3,
                          isCurved: false,
                          dotData: FlDotData(show: days.length < 40),
                          belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppPalette.accent.withValues(alpha: .25),
                                    AppPalette.accent.withValues(alpha: .01)
                                  ])))
                    ]))),
      const SizedBox(height: 8),
      Text(
          'Somente horas realizadas. A planilha não distribui o orçamento por dia.',
          style: TextStyle(fontSize: 10, color: AppPalette.secondary))
    ]));
    return LayoutBuilder(
        builder: (context, c) => c.maxWidth < 800
            ? Column(children: [
                SizedBox(height: 230, child: donut),
                const SizedBox(height: 12),
                SizedBox(height: 250, child: evolution)
              ])
            : SizedBox(
                height: 210,
                child: Row(children: [
                  Expanded(flex: 4, child: donut),
                  const SizedBox(width: 12),
                  Expanded(flex: 7, child: evolution)
                ])));
  }
}

class HoursRanking extends StatelessWidget {
  const HoursRanking(
      {super.key,
      required this.groups,
      required this.onSelect,
      this.title = 'Distribuição de horas'});
  final Map<String, int> groups;
  final ValueChanged<String> onSelect;
  final String title;
  @override
  Widget build(BuildContext context) {
    final entries = groups.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maximum =
        entries.isEmpty || entries.first.value == 0 ? 1 : entries.first.value;
    return HoursPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      if (entries.isEmpty) const Text('Nenhuma hora para exibir.'),
      for (final e in entries.take(8))
        Tooltip(
            message: '${e.key}: ${WorkDuration.format(e.value)}',
            child: InkWell(
                onTap: () => onSelect(e.key),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Expanded(
                          flex: 3,
                          child: Text(e.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12))),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 4,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                  value: e.value / maximum,
                                  minHeight: 7,
                                  color: AppPalette.accent,
                                  backgroundColor: AppPalette.border))),
                      const SizedBox(width: 12),
                      SizedBox(
                          width: 65,
                          child: Text(WorkDuration.format(e.value),
                              textAlign: TextAlign.end))
                    ]))))
    ]));
  }
}
