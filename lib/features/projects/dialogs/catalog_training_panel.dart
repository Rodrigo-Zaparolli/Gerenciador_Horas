import 'spreadsheet_mirror.dart';
import 'dart:convert';
import 'dart:async';
import '../../../data/services/native_local_files_service.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../data/services/project_excel_preview_service.dart';

class CatalogTrainingPanel extends StatefulWidget {
  const CatalogTrainingPanel(
      {super.key,
      required this.reference,
      required this.sheet,
      required this.range,
      this.request,
      this.onConfigure,
      this.onOpenAttendance,
      this.mirrorOwner,
      this.mirrorProject,
      this.mirrorRevision});
  final String reference, sheet, range;
  final String? mirrorOwner, mirrorProject, mirrorRevision;
  String get mirrorSection => 'catalog-summary|$sheet|$range';
  final NativeExcelRequest? request;
  final VoidCallback? onConfigure, onOpenAttendance;
  @override
  State<CatalogTrainingPanel> createState() => _CatalogTrainingPanelState();
}

class _CatalogTrainingPanelState extends State<CatalogTrainingPanel> {
  Uint8List? image;
  String? error;
  bool loading = false, fromSavedCopy = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    load(useSaved: true);
  }

  @override
  void didUpdateWidget(covariant CatalogTrainingPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reference != widget.reference ||
        oldWidget.sheet != widget.sheet ||
        oldWidget.range != widget.range ||
        oldWidget.mirrorOwner != widget.mirrorOwner ||
        oldWidget.mirrorProject != widget.mirrorProject ||
        oldWidget.mirrorRevision != widget.mirrorRevision) {
      load(useSaved: true);
    }
  }

  Future<void> load({bool useSaved = false}) async {
    final epoch = ++generation;
    if (useSaved) {
      final cached = SpreadsheetMirror.read(widget.mirrorOwner,
          widget.mirrorProject ?? '', widget.reference, widget.mirrorSection,
          revision: widget.mirrorRevision);
      if (cached?['image'] is String) {
        try {
          final bytes = base64Decode(cached!['image'] as String);
          if (bytes.isNotEmpty) {
            setState(() {
              image = bytes;
              fromSavedCopy = true;
              loading = false;
              error = null;
            });
            return;
          }
        } catch (_) {/* A malformed local copy is replaced by a fresh read. */}
      }
    }
    setState(() {
      loading = true;
      error = null;
      image = null;
    });
    try {
      final encoded =
          await ProjectExcelPreviewService(nativeRequest: widget.request)
              .renderRangeAsBase64(
                  fileReference: widget.reference,
                  rangeReference:
                      "'${widget.sheet.replaceAll("'", "''")}'!${widget.range}",
                  preserveLayout: true);
      final bytes = base64Decode(
          encoded.contains(',') ? encoded.split(',').last : encoded);
      if (!mounted || epoch != generation) return;
      SpreadsheetMirror.save(
          widget.mirrorOwner,
          widget.mirrorProject ?? '',
          widget.reference,
          widget.mirrorSection,
          {'image': base64Encode(bytes)},
          revision: widget.mirrorRevision);
      setState(() {
        image = bytes;
        fromSavedCopy = false;
        loading = false;
      });
    } catch (e) {
      if (!mounted || epoch != generation) return;
      setState(() {
        loading = false;
        error = e is NativeFilesException
            ? e.message
            : e is TimeoutException
                ? 'A leitura do resumo demorou mais que o esperado. Tente novamente.'
                : e is FormatException
                    ? 'A imagem do resumo retornada pela integra\u00e7\u00e3o n\u00e3o \u00e9 v\u00e1lida.'
                    : 'N\u00e3o foi poss\u00edvel carregar o resumo. Confira a aba, o intervalo e o arquivo na configura\u00e7\u00e3o.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  const Icon(Icons.school_outlined),
                  const SizedBox(width: 8),
                  const Expanded(
                      child: Text('Treinamento Catalog',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  IconButton(
                      tooltip: 'Atualizar treinamento',
                      onPressed: loading ? null : load,
                      icon: const Icon(Icons.refresh))
                ]),
                Text('${widget.sheet} · ${widget.range}',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                if (loading) const LinearProgressIndicator(),
                if (error != null)
                  Text(error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                if (error != null)
                  Wrap(spacing: 8, children: [
                    TextButton.icon(
                        onPressed: loading ? null : load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente')),
                    if (widget.onConfigure != null)
                      TextButton(
                          onPressed: widget.onConfigure,
                          child: const Text('Conferir configura\u00e7\u00e3o')),
                  ]),
                if (image != null)
                  Image.memory(image!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Text(
                          'A imagem retornada pela integração não é válida.')),
                if (fromSavedCopy)
                  const Text(
                      'Espelho salvo neste dispositivo. Use Atualizar para buscar mudan\u00e7as no Excel.',
                      style: TextStyle(fontSize: 11)),
                const SizedBox(height: 8),
                if (widget.onOpenAttendance != null)
                  Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                          onPressed: widget.onOpenAttendance,
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: const Text('Ver atendimentos'))),
                const Text(
                    'Tabela original do Excel, conforme o intervalo configurado.',
                    style: TextStyle(fontSize: 12)),
              ])));
}
