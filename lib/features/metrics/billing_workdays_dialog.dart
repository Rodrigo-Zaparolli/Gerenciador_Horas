import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/models/billing_work_calendar.dart';

class BillingWorkdaysSelection {
  const BillingWorkdaysSelection(this.calendar, this.overrideDays);
  final BillingWorkCalendar calendar;
  final int? overrideDays;
}

class BillingWorkdaysDialog extends StatefulWidget {
  const BillingWorkdaysDialog(
      {super.key,
      required this.month,
      required this.calendar,
      this.overrideDays});
  final DateTime month;
  final BillingWorkCalendar calendar;
  final int? overrideDays;
  @override
  State<BillingWorkdaysDialog> createState() => _BillingWorkdaysDialogState();
}

class _BillingWorkdaysDialogState extends State<BillingWorkdaysDialog> {
  late final TextEditingController _days;
  late List<BillingLeavePeriod> _leaves;
  late List<DateTime> _holidays;
  int? _override;
  bool _invalid = false;
  BillingLeaveKind _kind = BillingLeaveKind.individual;
  BillingWorkCalendar get _calendar =>
      BillingWorkCalendar(leaves: _leaves, holidays: _holidays);
  String date(DateTime day) =>
      '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
  @override
  void initState() {
    super.initState();
    _leaves = [...widget.calendar.leaves];
    _holidays = [...widget.calendar.holidays];
    _override = widget.overrideDays;
    _days = TextEditingController(
        text: '${_override ?? _calendar.workdays(widget.month)}');
  }

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  void automatic() {
    _override = null;
    _invalid = false;
    _days.text = '${_calendar.workdays(widget.month)}';
  }

  Future<void> addLeave() async {
    final range = await showDateRangePicker(
        context: context,
        initialEntryMode: DatePickerEntryMode.input,
        initialDateRange: DateTimeRange(
            start: widget.month,
            end: DateTime(widget.month.year, widget.month.month + 1, 0)),
        firstDate: DateTime(widget.month.year - 5),
        lastDate: DateTime(widget.month.year + 6),
        helpText: 'Período de férias — início e fim inclusivos',
        saveText: 'Adicionar',
        confirmText: 'Adicionar',
        cancelText: 'Cancelar');
    if (!mounted || range == null) return;
    setState(() {
      _leaves.add(BillingLeavePeriod(range.start, range.end, kind: _kind));
      automatic();
    });
  }

  Future<void> addHoliday() async {
    final day = await showDatePicker(
        context: context,
        initialDate: widget.month,
        firstDate: DateTime(widget.month.year - 5),
        lastDate: DateTime(widget.month.year + 6),
        helpText: 'Feriado ou folga',
        confirmText: 'Adicionar',
        cancelText: 'Cancelar');
    if (!mounted || day == null) return;
    setState(() {
      if (!_holidays.any((other) => billingDate(other) == billingDate(day))) {
        _holidays.add(day);
      }
      automatic();
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Calendário de trabalho'),
        content: SizedBox(
            width: 480,
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .6),
                child: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(
                          'Mês: ${widget.month.month.toString().padLeft(2, '0')}/${widget.month.year}'),
                      const SizedBox(height: 8),
                      const Text(
                          'Informe os dias de trabalho do mês inteiro. O necessário por dia divide o saldo da meta pelos dias de trabalho restantes após hoje. Fins de semana, férias e folgas são descontados automaticamente.'),
                      const SizedBox(height: 14),
                      TextFormField(
                          controller: _days,
                          key: const ValueKey('billing-available-days'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: InputDecoration(
                              labelText: 'Dias de trabalho no mês',
                              helperText:
                                  'Automático: ${_calendar.workdays(widget.month)} dias',
                              errorText:
                                  _invalid ? 'Informe de 0 a 31 dias.' : null),
                          onChanged: (value) => setState(() {
                                final days = int.tryParse(value);
                                _invalid =
                                    days == null || days < 0 || days > 31;
                                _override = days;
                              })),
                      TextButton(
                          onPressed: () => setState(automatic),
                          child: const Text('Usar contagem automática')),
                      const Divider(),
                      const Text('Férias',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                                width: 180,
                                child: DropdownButton<BillingLeaveKind>(
                                    isExpanded: true,
                                    value: _kind,
                                    items: const [
                                      DropdownMenuItem(
                                          value: BillingLeaveKind.individual,
                                          child: Text('Individuais')),
                                      DropdownMenuItem(
                                          value: BillingLeaveKind.collective,
                                          child: Text('Coletivas'))
                                    ],
                                    onChanged: (value) => setState(
                                        () => _kind = value ?? _kind))),
                            TextButton.icon(
                                key: const ValueKey('add-billing-leave'),
                                onPressed: addLeave,
                                icon: const Icon(Icons.add),
                                label: const Text('Adicionar período')),
                          ]),
                      for (var i = 0; i < _leaves.length; i++)
                        Row(children: [
                          Expanded(
                              child: Text(
                                  '${_leaves[i].kind == BillingLeaveKind.collective ? 'Coletivas' : 'Individuais'}: ${date(_leaves[i].start)} a ${date(_leaves[i].end)}')),
                          IconButton(
                              tooltip: 'Remover período',
                              onPressed: () => setState(() {
                                    _leaves.removeAt(i);
                                    automatic();
                                  }),
                              icon: const Icon(Icons.close, size: 18))
                        ]),
                      const Divider(),
                      Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Feriados e folgas',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            TextButton.icon(
                                onPressed: addHoliday,
                                icon: const Icon(Icons.add),
                                label: const Text('Adicionar dia')),
                          ]),
                      for (var i = 0; i < _holidays.length; i++)
                        Row(children: [
                          Expanded(child: Text(date(_holidays[i]))),
                          IconButton(
                              tooltip: 'Remover dia',
                              onPressed: () => setState(() {
                                    _holidays.removeAt(i);
                                    automatic();
                                  }),
                              icon: const Icon(Icons.close, size: 18))
                        ]),
                    ])))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: _invalid
                  ? null
                  : () => Navigator.pop(
                      context, BillingWorkdaysSelection(_calendar, _override)),
              child: const Text('Aplicar'))
        ],
      );
}
