import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/models/billing_work_calendar.dart';

/// Keeps both endpoints visible, including vacations spanning different years.
class BillingLeaveDialog extends StatefulWidget {
  const BillingLeaveDialog(
      {super.key, required this.month, this.initial, this.holidays = const []});
  final DateTime month;
  final BillingLeavePeriod? initial;
  final List<DateTime> holidays;

  @override
  State<BillingLeaveDialog> createState() => _BillingLeaveDialogState();
}

class _BillingLeaveDialogState extends State<BillingLeaveDialog> {
  final _form = GlobalKey<FormState>();
  late DateTime _start, _end;
  bool _invalidRange = false;
  late final TextEditingController _startText, _endText;
  @override
  void initState() {
    super.initState();
    _start = widget.initial?.start ?? widget.month;
    _end = widget.initial?.end ??
        DateTime(widget.month.year, widget.month.month + 1, 0);
    _startText = TextEditingController(text: date(_start));
    _endText = TextEditingController(text: date(_end));
  }

  String date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  void dispose() {
    _startText.dispose();
    _endText.dispose();
    super.dispose();
  }

  DateTime? parse(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 8) return null;
    final day = int.parse(digits.substring(0, 2));
    final month = int.parse(digits.substring(2, 4));
    final year = int.parse(digits.substring(4));
    final d = DateTime(year, month, day);
    return d.day == day &&
            d.month == month &&
            d.year == year &&
            year >= widget.month.year - 5 &&
            year < widget.month.year + 6
        ? d
        : null;
  }

  void select(bool start, DateTime value, {bool fromCalendar = true}) =>
      setState(() {
        if (start) {
          _start = value;
        } else {
          _end = value;
        }
        if (fromCalendar) {
          final controller = start ? _startText : _endText;
          controller.text = date(value);
        }
        _invalidRange = billingDate(_end).isBefore(billingDate(_start));
      });

  int get days {
    var count = 0;
    for (var d = billingDate(_start);
        !d.isAfter(billingDate(_end));
        d = d.add(const Duration(days: 1))) {
      if (d.weekday <= DateTime.friday &&
          !widget.holidays.any((h) => billingDate(h) == d)) {
        count++;
      }
    }
    return count;
  }

  Widget endpoint(bool start) {
    final value = start ? _start : _end;
    final first = DateTime(widget.month.year - 5);
    final last = DateTime(widget.month.year + 6);
    return SizedBox(
        width: 310,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(start ? 'Início das férias' : 'Término das férias',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextFormField(
                  key: ValueKey(start ? 'leave-start' : 'leave-end'),
                  controller: start ? _startText : _endText,
                  keyboardType: TextInputType.datetime,
                  inputFormatters: [vacationDateFormatter],
                  decoration: InputDecoration(
                      labelText: start ? 'Data de início' : 'Data de término',
                      hintText: 'dd/mm/aaaa'),
                  validator: (text) => parse(text ?? '') == null
                      ? 'Informe uma data válida.'
                      : null,
                  onChanged: (text) {
                    final d = parse(text);
                    if (d != null) select(start, d, fromCalendar: false);
                  },
                  onSaved: (text) {
                    final d = parse(text!);
                    if (d != null) {
                      if (start) {
                        _start = d;
                      } else {
                        _end = d;
                      }
                    }
                  }),
              CalendarDatePicker(
                  key: ValueKey(
                      'calendar-${start ? 'start' : 'end'}-${value.toIso8601String()}'),
                  initialDate: value,
                  firstDate: first,
                  lastDate: last,
                  onDateChanged: (d) => select(start, d)),
            ]));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          insetPadding: const EdgeInsets.all(16),
          title: Text(
              widget.initial == null ? 'Adicionar férias' : 'Editar férias'),
          content: SizedBox(
              width: 656,
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .72),
                  child: SingleChildScrollView(
                      child: Form(
                          key: _form,
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LayoutBuilder(
                                    builder: (_, constraints) => constraints
                                                .maxWidth >=
                                            630
                                        ? Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                                Expanded(child: endpoint(true)),
                                                const SizedBox(width: 20),
                                                Expanded(child: endpoint(false))
                                              ])
                                        : Column(children: [
                                            endpoint(true),
                                            const SizedBox(height: 16),
                                            endpoint(false)
                                          ])),
                                const Divider(),
                                Text(
                                    _invalidRange
                                        ? 'O término deve ser igual ou posterior ao início.'
                                        : '${date(_start)} a ${date(_end)} · $days dias úteis no período',
                                    style: _invalidRange
                                        ? TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error)
                                        : null),
                                const SizedBox(height: 4),
                                const Text(
                                    'Início e término inclusivos. Períodos sobrepostos são descontados uma única vez.'),
                              ]))))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  _form.currentState!.save();
                  setState(() => _invalidRange =
                      billingDate(_end).isBefore(billingDate(_start)));
                  if (!_invalidRange) {
                    Navigator.pop(
                        context, DateTimeRange(start: _start, end: _end));
                  }
                },
                child: Text(widget.initial == null ? 'Adicionar' : 'Salvar')),
          ]);
}

/// Accepts typed or pasted DDMMYYYY and keeps cursor position while editing.
final vacationDateFormatter =
    TextInputFormatter.withFunction((oldValue, value) {
  final digits = value.text.replaceAll(RegExp(r'\D'), '');
  if (digits.length > 8) return oldValue;
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i == 2 || i == 4) buffer.write('/');
    buffer.write(digits[i]);
  }
  final text = buffer.toString();
  final cursor = value.selection.extentOffset.clamp(0, value.text.length);
  final before =
      value.text.substring(0, cursor).replaceAll(RegExp(r'\D'), '').length;
  final offset = before + (before > 2 ? 1 : 0) + (before > 4 ? 1 : 0);
  return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)));
});
