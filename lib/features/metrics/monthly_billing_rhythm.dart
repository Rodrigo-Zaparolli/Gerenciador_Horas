import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';
import '../../domain/models/monthly_billing_plan.dart';
import '../../domain/models/work_duration.dart';

class MonthlyBillingRhythm extends StatefulWidget {
  const MonthlyBillingRhythm(
      {super.key,
      required this.month,
      required this.now,
      required this.goalMinutes,
      required this.billedMinutes,
      required this.averageMinutes,
      required this.activeDays,
      required this.dailyCapacityMinutes,
      required this.color});
  final DateTime month, now;
  final int goalMinutes,
      billedMinutes,
      averageMinutes,
      activeDays,
      dailyCapacityMinutes;
  final Color color;
  @override
  State<MonthlyBillingRhythm> createState() => _MonthlyBillingRhythmState();
}

class _MonthlyBillingRhythmState extends State<MonthlyBillingRhythm> {
  int? overrideDays;
  @override
  void didUpdateWidget(covariant MonthlyBillingRhythm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month.year != widget.month.year ||
        oldWidget.month.month != widget.month.month) {
      overrideDays = null;
    }
  }

  String time(int minutes) => WorkDuration.format(minutes);
  Future<void> editDays(MonthlyBillingPlan plan) async {
    var value = plan.availableDays;
    final selected = await showDialog<int>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                  title: const Text('Dias disponíveis para a meta'),
                  content: SizedBox(
                      width: 360,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text(
                            'A contagem automática considera segunda a sexta, a partir de amanhã. Ajuste para feriados, férias ou dias adicionais de trabalho. O ajuste vale para esta consulta.'),
                        const SizedBox(height: 16),
                        TextFormField(
                            initialValue: '$value',
                            autofocus: true,
                            key: const ValueKey('billing-available-days'),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: InputDecoration(
                                labelText: 'Dias disponíveis',
                                errorText: value < 0 || value > 31
                                    ? 'Informe de 0 a 31 dias.'
                                    : null),
                            onChanged: (text) =>
                                update(() => value = int.tryParse(text) ?? -1)),
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, -1),
                        child: const Text('Usar contagem automática')),
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: value >= 0 && value <= 31
                            ? () => Navigator.pop(context, value)
                            : null,
                        child: const Text('Aplicar')),
                  ],
                )));
    if (!mounted || selected == null) return;
    setState(() => overrideDays = selected == -1 ? null : selected);
  }

  @override
  Widget build(BuildContext context) {
    final plan = MonthlyBillingPlan(
        month: widget.month,
        now: widget.now,
        goalMinutes: widget.goalMinutes,
        billedMinutes: widget.billedMinutes,
        dailyCapacityMinutes: widget.dailyCapacityMinutes,
        availableDaysOverride: overrideDays);
    final required = plan.requiredMinutesPerDay;
    final achieved = widget.goalMinutes > 0 && plan.remainingMinutes == 0;
    final accent =
        plan.exceedsDailyCapacity ? AppPalette.danger : AppPalette.accent;
    Widget card(
            {required String title,
            required String value,
            required String detail,
            required IconData icon,
            required Color color,
            Widget? action}) =>
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: AppVisuals.panel(accent: color, prominent: true),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  width: 32,
                  height: 32,
                  decoration: AppVisuals.iconTile(accent: color),
                  child: Icon(icon, color: color)),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: TextStyle(
                            color: AppPalette.secondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(value,
                        style: TextStyle(
                            color: AppPalette.readableText(color),
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(detail,
                        style: TextStyle(
                            color: AppPalette.secondary, fontSize: 11)),
                    if (action != null) action,
                  ])),
            ]));
    final average = card(
        title: 'Média cobrada por dia',
        value: time(widget.averageMinutes),
        detail:
            '${time(widget.billedMinutes)} cobradas em ${widget.activeDays} dias com apontamentos.',
        icon: Icons.receipt_long_outlined,
        color: widget.color);
    final forecast = card(
        title: 'Necessário por dia para atingir a meta',
        value: widget.goalMinutes <= 0
            ? 'Sem meta'
            : achieved
                ? 'Meta atingida'
                : required == null
                    ? 'Sem dias disponíveis'
                    : time(required),
        detail: plan.closed && !achieved
            ? 'Período encerrado.'
            : '${time(plan.remainingMinutes)} restantes / ${plan.availableDays} dias disponíveis.',
        icon: Icons.trending_up,
        color: achieved ? widget.color : accent,
        action: plan.closed
            ? null
            : TextButton.icon(
                key: const ValueKey('edit-billing-days'),
                onPressed: () => editDays(plan),
                icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                label: Text(
                    '${plan.availableDays} dias disponíveis${overrideDays == null ? '' : ' (ajustado)'}')));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Ritmo de cobrança',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 760
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: average),
                  const SizedBox(width: 10),
                  Expanded(child: forecast)
                ])
              : Column(
                  children: [average, const SizedBox(height: 10), forecast])),
      if (plan.exceedsDailyCapacity)
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                'O ritmo necessário supera a jornada diária configurada de ${time(widget.dailyCapacityMinutes)}.',
                style: TextStyle(
                    color: AppPalette.readableText(AppPalette.danger),
                    fontSize: 12))),
    ]);
  }
}
