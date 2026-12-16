import 'billing_workdays_dialog.dart';
import '../../domain/models/billing_work_calendar.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';
import '../../domain/models/monthly_billing_plan.dart';
import '../../domain/models/work_duration.dart';
import '../../core/platform/local_user_state.dart';
import '../../data/services/billing_calendar_store.dart';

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
      this.userId,
      this.onWorkdaysChanged,
      required this.color});
  final DateTime month, now;
  final int goalMinutes,
      billedMinutes,
      averageMinutes,
      activeDays,
      dailyCapacityMinutes;
  final Color color;
  final bool compact;
  final String? userId;
  final VoidCallback? onWorkdaysChanged;
  @override
  State<MonthlyBillingRhythm> createState() => _MonthlyBillingRhythmState();
}

class _MonthlyBillingRhythmState extends State<MonthlyBillingRhythm> {
  int? overrideDays;
  BillingWorkCalendar _calendar = const BillingWorkCalendar();
  static const _preference = 'metrics.billing.workdays';
  final Map<String, int> _monthlyDays = {};
  String get _monthKey => '${widget.month.year}-${widget.month.month}';
  bool _loading = false;
  bool _saving = false;
  bool _syncFailed = false;

  Future<void> _loadAccountCalendar() async {
    final uid = widget.userId;
    if (uid == null || LocalUserState.memory != null) return;
    setState(() => _loading = true);
    final store = BillingCalendarStore(uid);
    final data = await store.load();
    if (!mounted || widget.userId != uid) return;
    setState(() {
      _restoreDays(data);
      _loading = false;
      _syncFailed = store.loadFailed || BillingCalendarStore.pending(uid);
    });
    widget.onWorkdaysChanged?.call();
  }

  void _restoreDays([Map<String, dynamic>? accountData]) {
    _calendar = BillingWorkCalendar.fromJson(
        accountData?['billingCalendar'] is Map
            ? Map<String, dynamic>.from(accountData!['billingCalendar'])
            : LocalUserState.read(widget.userId, 'metrics.billing.calendar'));
    _monthlyDays.clear();
    final saved = accountData?['billingWorkdays'] is Map
        ? Map<String, dynamic>.from(accountData!['billingWorkdays'])
        : LocalUserState.read(widget.userId, _preference);
    if (saved != null) {
      for (final entry in saved.entries) {
        if (entry.value is int && entry.value >= 0 && entry.value <= 31) {
          _monthlyDays[entry.key] = entry.value as int;
        }
      }
    }
    overrideDays = _monthlyDays[_monthKey];
  }

  @override
  void initState() {
    super.initState();
    _restoreDays();
    _loadAccountCalendar();
  }

  @override
  void didUpdateWidget(covariant MonthlyBillingRhythm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _loading = false;
      _saving = false;
      _syncFailed = false;
      _restoreDays();
      _loadAccountCalendar();
    } else if (oldWidget.month.year != widget.month.year ||
        oldWidget.month.month != widget.month.month) {
      overrideDays = _monthlyDays[_monthKey];
    }
  }

  String time(int minutes) => WorkDuration.format(minutes);
  Future<void> editDays(MonthlyBillingPlan plan) async {
    final uid = widget.userId;
    final selected = await showDialog<BillingWorkdaysSelection>(
        context: context,
        builder: (context) => BillingWorkdaysDialog(
            month: widget.month,
            calendar: _calendar,
            overrideDays: overrideDays));
    if (!mounted || widget.userId != uid || selected == null) return;
    setState(() {
      _calendar = selected.calendar;
      overrideDays = selected.overrideDays;
      if (overrideDays == null) {
        _monthlyDays.remove(_monthKey);
      } else {
        _monthlyDays[_monthKey] = overrideDays!;
      }
    });
    LocalUserState.write(widget.userId, _preference, _monthlyDays);
    LocalUserState.write(
        widget.userId, 'metrics.billing.calendar', _calendar.toJson());
    widget.onWorkdaysChanged?.call();
    if (uid != null && LocalUserState.memory == null) {
      setState(() => _saving = true);
      final store = BillingCalendarStore(uid);
      final saved = await store.save({
        'billingCalendar': _calendar.toJson(),
        'billingWorkdays': Map<String, int>.from(_monthlyDays),
      });
      if (!mounted || widget.userId != uid) return;
      setState(() {
        _saving = false;
        _syncFailed = !saved;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(saved
              ? 'Calendário salvo na sua conta.'
              : store.localSaved
                  ? 'Calendário guardado neste navegador, mas ainda não foi salvo na conta. Tente sincronizar novamente.'
                  : 'Não foi possível salvar o calendário. Mantenha esta tela aberta e tente sincronizar novamente.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = MonthlyBillingPlan(
        month: widget.month,
        now: widget.now,
        goalMinutes: widget.goalMinutes,
        billedMinutes: widget.billedMinutes,
        dailyCapacityMinutes: widget.dailyCapacityMinutes,
        availableDaysOverride: overrideDays,
        calendar: _calendar);
    final required = plan.requiredMinutesPerDay;
    final accent =
        plan.exceedsDailyCapacity ? AppPalette.danger : AppPalette.accent;
    Widget card(
        {required String title,
        required String value,
        required String detail,
        required IconData icon,
        required Color color,
        Widget? action}) {
      final valueLabel = Text(value,
          style: TextStyle(
              color: AppPalette.readableText(color),
              fontSize: widget.compact ? 20 : 24,
              fontWeight: FontWeight.w800));
      final detailLabel = Tooltip(
          message: detail,
          child: Text(detail,
              maxLines: widget.compact ? 1 : null,
              overflow: widget.compact ? TextOverflow.ellipsis : null,
              style: TextStyle(
                  color: AppPalette.secondary,
                  fontSize: widget.compact ? 10 : 11)));
      final inline = widget.compact && RegExp(r'^\d+:\d{2}$').hasMatch(value);
      return Container(
          padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 8 : 12,
              vertical: widget.compact ? 6 : 10),
          decoration: AppVisuals.panel(accent: color, prominent: true),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: widget.compact ? 20 : 32,
                height: widget.compact ? 20 : 32,
                decoration: AppVisuals.iconTile(accent: color),
                child:
                    Icon(icon, color: color, size: widget.compact ? 16 : 24)),
            SizedBox(width: widget.compact ? 6 : 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      maxLines: widget.compact ? 1 : null,
                      overflow: widget.compact ? TextOverflow.ellipsis : null,
                      style: TextStyle(
                          color: AppPalette.secondary,
                          fontSize: widget.compact ? 11 : 12,
                          fontWeight: FontWeight.w600)),
                  SizedBox(height: widget.compact ? 2 : 4),
                  if (inline)
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          valueLabel,
                          const SizedBox(width: 8),
                          Flexible(child: detailLabel),
                        ])
                  else ...[valueLabel, const SizedBox(height: 4), detailLabel],
                  if (action != null) action,
                ])),
          ]));
    }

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
        onPressed: _loading || _saving ? null : () => editDays(plan),
        icon: const Icon(Icons.edit_calendar_outlined, size: 16),
        label: Text(
            '${plan.availableDays} dias no mês${overrideDays == null ? '' : ' (ajustado)'}'));
    final forecast = card(
        title: widget.compact
            ? 'Necessário por dia'
            : 'Necessário por dia para atingir a meta',
        value: widget.goalMinutes <= 0
            ? 'Sem meta'
            : required == null
                ? 'Sem dias disponíveis'
                : time(required),
        detail: widget.compact
            ? plan.remainingMinutes == 0
                ? 'Meta atingida'
                : '${time(plan.remainingMinutes)} / ${plan.remainingDays} dias restantes'
            : '${time(plan.remainingMinutes)} restantes / ${plan.remainingDays} dias de trabalho após hoje.',
        icon: Icons.trending_up,
        color: accent,
        action: widget.compact ? null : daysAction);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(
            child: Text('Ritmo de cobrança',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
        if (widget.compact)
          Tooltip(
              message: 'Ajustar dias de trabalho do mês', child: daysAction),
      ]),
      const SizedBox(height: 4),
      if (_loading || _saving)
        Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
                _saving
                    ? 'Salvando calendário na conta…'
                    : 'Carregando calendário da conta…',
                style: const TextStyle(fontSize: 11))),
      if (_syncFailed && !_loading && !_saving)
        TextButton.icon(
            onPressed: _loadAccountCalendar,
            icon: const Icon(Icons.sync_problem, size: 16),
            label: const Text(
                'Calendário pendente de sincronização. Tentar novamente')),
      LayoutBuilder(
          builder: (context, c) => c.maxWidth >= (widget.compact ? 360 : 760)
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: average),
                  const SizedBox(width: 6),
                  Expanded(child: forecast)
                ])
              : Column(
                  children: [average, const SizedBox(height: 6), forecast])),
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
