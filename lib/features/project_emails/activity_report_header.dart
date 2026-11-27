import 'package:flutter/material.dart';

/// Same two-column report header used in the Outlook HTML table.
class ActivityReportHeader extends StatelessWidget {
  const ActivityReportHeader({super.key});
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: SizedBox(
            height: 132,
            child: Row(children: [
              const Expanded(
                  flex: 2,
                  child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('RELAT\u00d3RIO DE ATIVIDADES REALIZADAS',
                          style: TextStyle(
                              fontFamily: 'Times New Roman',
                              fontSize: 18,
                              fontWeight: FontWeight.bold)))),
              VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 8,
                  endIndent: 8,
                  color: Theme.of(context).colorScheme.outline),
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Image.asset(
                              'assets/images/email_report_cyncly.png',
                              width: 138,
                              height: 39,
                              fit: BoxFit.contain,
                              semanticLabel: 'Cyncly')))),
            ])),
      );
}
