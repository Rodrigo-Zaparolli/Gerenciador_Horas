part of '../completed_projects_screen.dart';

// Exporta os registros recebidos, preservando o formato e o fluxo de download.
extension _CompletedProjectExport on _CompletedProjectsScreenState {
  Future<void> _exportCompleted(List<Map<String, dynamic>> projects) async {
    String cell(dynamic value) {
      var text = value?.toString() ?? '';
      if (RegExp(r'^[=+@\-\t\r]').hasMatch(text)) text = "'$text";
      return '"${text.replaceAll('"', '""')}"';
    }

    final csv = [
      ['ID', 'Cliente', 'Servico', 'Lider', 'Horas'],
      for (final p in projects)
        [
          p['id'],
          p['client'],
          p['serviceType'],
          p['leader'],
          p['estimatedHours']
        ]
    ].map((row) => row.map(cell).join(';')).join('\r\n');
    if (kIsWeb) {
      downloadBytes(
          fileName: 'projetos-finalizados.csv',
          bytes: Uint8List.fromList(utf8.encode('\ufeff$csv')),
          mimeType: 'text/csv;charset=utf-8');
    } else {
      await Clipboard.setData(ClipboardData(text: csv));
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Tabela copiada para a area de transferencia.')));
    }
  }
}
