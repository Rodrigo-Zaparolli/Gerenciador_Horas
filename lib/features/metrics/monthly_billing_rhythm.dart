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
      this.compact = false,
      required this.color});
  final DateTime month, now;
  final int goalMinutes,
      billedMinutes,
      averageMinutes,
      activeDays,
      dailyCapacityMinutes;
  final Color color;
  final bool compact;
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
            padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 10 : 12,
                vertical: widget.compact ? 8 : 10),
            decoration: AppVisuals.panel(accent: color, prominent: true),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  width: widget.compact ? 24 : 32,
                  height: widget.compact ? 24 : 32,
                  decoration: AppVisuals.iconTile(accent: color),
                  child:
                      Icon(icon, color: color, size: widget.compact ? 18 : 24)),
              SizedBox(width: widget.compact ? 6 : 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: TextStyle(
                            color: AppPalette.secondary,
                            fontSize: widget.compact ? 11 : 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(value,
                        style: TextStyle(
                            color: AppPalette.readableText(color),
                            fontSize: widget.compact ? 22 : 24,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(detail,
                        style: TextStyle(
                            color: AppPalette.secondary, fontSize: 11)),
                    if (action != null) action,
                  ])),
            ]));
    final average = card(
        title: widget.compact ? 'Média cobrada/dia' : 'Média cobrada por dia',
        value: time(widget.averageMinutes),
        detail: widget.compact
            ? '${widget.activeDays} dias registrados'
            : '${time(widget.billedMinutes)} cobradas em ${widget.activeDays} dias com apontamentos.',
        icon: Icons.receipt_long_outlined,
        color: widget.color);
    final daysAction = TextButton.icon(
        key: const ValueKey('edit-billing-days'),
        style: widget.compact
            ? TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                textStyle: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(fontSize: 11))
            : null,
        onPressed: () => editDays(plan),
        icon: const Icon(Icons.edit_calendar_outlined, size: 16),
        label: Text(
            '${plan.availableDays} dias${widget.compact ? '' : ' disponíveis'}${overrideDays == null ? '' : ' (ajustado)'}'));
    final forecast = card(
        title: widget.compact
            ? 'Necessário por dia'
            : 'Necessário por dia para atingir a meta',
        value: widget.goalMinutes <= 0
            ? 'Sem meta'
            : achieved
                ? 'Meta atingida'
                : required == null
                    ? 'Sem dias disponíveis'
                    : time(required),
        detail: plan.closed && !achieved
            ? 'Período encerrado.'
            : widget.compact
                ? '${time(plan.remainingMinutes)} / ${plan.availableDays} dias'
                : '${time(plan.remainingMinutes)} restantes / ${plan.availableDays} dias disponíveis.',
        icon: Icons.trending_up,
        color: achieved ? widget.color : accent,
        action: widget.compact || plan.closed ? null : daysAction);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(
            child: Text('Ritmo de cobrança',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
        if (widget.compact && !plan.closed)
          Tooltip(message: 'Ajustar dias disponíveis', child: daysAction),
      ]),
      const SizedBox(height: 8),
      LayoutBuilder(
          builder: (context, c) => c.maxWidth >= (widget.compact ? 360 : 760)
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
