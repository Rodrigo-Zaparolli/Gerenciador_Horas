import 'dart:convert';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/platform/local_files.dart';
import '../../data/services/file_download.dart';
import '../../domain/models/work_duration.dart';
import 'hours_data.dart';
import '../tasks/task_pdf_report.dart' show reportDescriptionChunks;

List<List<String>> hoursExportRows(List<HoursRow> rows,
        {required bool detailed}) =>
    detailed
        ? [
            [
              'Projeto',
              'Cliente',
              'Trabalho / vínculo',
              'Data',
              'Início',
              'Fim',
              'Duração',
              'Descrição',
              'Registro'
            ],
            for (final row in rows)
              for (final log in row.logs)
                [
                  row.source.project.id,
                  row.source.project.client,
                  '${log.targetId} · ${log.taskName ?? ''}',
                  log.dateFormatted,
                  log.startTime,
                  log.endTime,
                  WorkDuration.format(WorkDuration.minutes(log)),
                  log.description ?? '',
                  log.isRegistered ? 'Registrado' : 'Em elaboração'
                ]
          ]
        : [
            [
              'Projeto',
              'Cliente',
              'Trabalhos',
              'Planejadas (total)',
              'Realizadas (filtro)',
              'Saldo',
              'Excedentes',
              'Consumo',
              'Status'
            ],
            for (final row in rows)
              [
                row.source.project.id,
                row.source.project.client,
                '${row.matchedTasks.length}',
                WorkDuration.format(row.planned),
                WorkDuration.format(row.actual),
                WorkDuration.format(row.balance),
                WorkDuration.format(row.excess),
                row.ratio == null
                    ? 'Sem previsão'
                    : '${(row.ratio! * 100).toStringAsFixed(1)}%',
                row.source.archived ? 'Finalizado' : row.source.project.status
              ]
          ];

String hoursCsv(List<List<String>> rows) =>
    '\ufeff${rows.map((row) => row.map((value) {
          // Prevent formula injection in spreadsheet applications.
          final text =
              RegExp(r'^\s*[=+@\-\t\r]').hasMatch(value) ? "'$value" : value;
          return '"${text.replaceAll('"', '""')}"';
        }).join(';')).join('\r\n')}';

Uint8List hoursExcel(List<List<String>> rows) {
  final excel = Excel.createExcel();
  final sheet = excel['Horas'];
  excel.delete('Sheet1');
  for (final row in rows) {
    sheet.appendRow(row.map((s) => TextCellValue(s)).toList());
  }
  sheet.setColumnWidth(0, 16);
  sheet.setColumnWidth(1, 44);
  sheet.setColumnWidth(2, 36);
  return Uint8List.fromList(excel.encode()!);
}

Future<void> saveHoursFile(String filename, Uint8List bytes, String mime,
    bool Function() authorized) async {
  if (!authorized()) throw StateError('A conta mudou.');
  if (kIsWeb) {
    downloadBytes(fileName: filename, bytes: bytes, mimeType: mime);
  } else {
    final path = await FilePicker.platform
        .saveFile(fileName: filename, dialogTitle: 'Salvar relatório de horas');
    if (!authorized()) throw StateError('A conta mudou.');
    if (path != null) await writeLocalBytes(path, bytes);
  }
}

Future<Uint8List> hoursPdf(
    List<List<String>> rows, String filterDescription) async {
  final fonts = await Future.wait([
    rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
  ]);
  final document = pw.Document(
      theme: pw.ThemeData.withFont(
          base: pw.Font.ttf(fonts[0]), bold: pw.Font.ttf(fonts[1])));
  // Chunk long descriptions so every continuation fits an A4 page.
  final printable = <List<String>>[];
  for (final row in rows.skip(1)) {
    final chunks = [
      for (final text in row)
        [
          for (final chunk in reportDescriptionChunks(text))
            for (var i = 0; i < chunk.length; i += 160)
              chunk.substring(
                  i, chunk.length < i + 160 ? chunk.length : i + 160)
        ]
    ];
    final count =
        chunks.fold<int>(1, (n, parts) => n > parts.length ? n : parts.length);
    for (var i = 0; i < count; i++) {
      printable
          .add([for (final parts in chunks) i < parts.length ? parts[i] : '']);
    }
  }
  document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      maxPages: 10000,
      margin: const pw.EdgeInsets.all(24),
      header: (_) =>
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Central de Horas dos Projetos',
                style:
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Text(filterDescription, style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 12)
          ]),
      footer: (c) => pw.Text(
          'Consulta de horas · ${c.pageNumber} / ${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 8)),
      build: (_) => [
            pw.TableHelper.fromTextArray(
                headers: rows.first,
                data: printable,
                cellStyle: const pw.TextStyle(fontSize: 7),
                headerStyle:
                    pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                cellPadding: const pw.EdgeInsets.all(4))
          ]));
  return document.save();
}

Future<void> exportHours(List<HoursRow> rows,
    {required String format,
    required bool detailed,
    required String description,
    required bool Function() authorized}) async {
  void check() {
    if (!authorized()) throw StateError('A conta ou as permissões mudaram.');
  }

  check();
  final data = hoursExportRows(rows, detailed: detailed);
  final name = 'central-horas-${detailed ? 'lancamentos' : 'projetos'}';
  switch (format) {
    case 'csv':
      final bytes = Uint8List.fromList(utf8.encode(hoursCsv(data)));
      check();
      await saveHoursFile(
          '$name.csv', bytes, 'text/csv;charset=utf-8', authorized);
    case 'xlsx':
      final bytes = hoursExcel(data);
      check();
      await saveHoursFile(
          '$name.xlsx',
          bytes,
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          authorized);
    case 'pdf':
      final bytes = await hoursPdf(data, description);
      check();
      await saveHoursFile('$name.pdf', bytes, 'application/pdf', authorized);
    case 'print':
      final bytes = await hoursPdf(data, description);
      check();
      await Printing.layoutPdf(onLayout: (_) async {
        check();
        return bytes;
      });
  }
}
