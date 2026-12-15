part of 'comment_settings_dialog.dart';

extension _CommentSettingsTransferActions on _CommentSettingsSession {
  CommentSettingsTransfer _transferDraft() =>
      CommentSettingsTransfer.fromSettings(
          etiquetas: etiquetasTemp, campos: camposTemp, modelos: modelosTemp);

  Future<void> _exportSettings(BuildContext context, StateSetter update) async {
    if (salvandoConfiguracoes) return;
    update(() => salvandoConfiguracoes = true);
    try {
      final text = _transferDraft().encode();
      final bytes = Uint8List.fromList(utf8.encode(text));
      final date = DateTime.now().toIso8601String().replaceAll(':', '-');
      final name = 'configuracoes_comentarios_$date.json';
      if (kIsWeb) {
        downloadBytes(
            fileName: name, bytes: bytes, mimeType: 'application/json');
      } else {
        final path = await FilePicker.platform.saveFile(
            fileName: name, type: FileType.custom, allowedExtensions: ['json']);
        if (path == null) return;
        await writeLocalBytes(path, bytes);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Configurações exportadas. Contatos dos clientes não foram incluídos.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Não foi possível exportar: $error')));
      }
    } finally {
      if (context.mounted) update(() => salvandoConfiguracoes = false);
    }
  }

  Future<void> _importSettings(BuildContext context, StateSetter update) async {
    if (salvandoConfiguracoes) return;
    update(() => salvandoConfiguracoes = true);
    try {
      final selected = await FilePicker.platform.pickFiles(
          type: FileType.custom, allowedExtensions: ['json'], withData: true);
      if (selected == null || !context.mounted) return;
      final bytes = selected.files.single.bytes;
      if (bytes == null || bytes.length > 900 * 1024) {
        throw const FormatException(
            'Selecione um arquivo de configurações de até 900 KB.');
      }
      final incoming = CommentSettingsTransfer.decode(utf8.decode(bytes));
      final merged = incoming.mergeInto(_transferDraft());
      if (!context.mounted) return;
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (confirmation) => AlertDialog(
                title: const Text('Importar configurações dos comentários'),
                content: Text('${incoming.etiquetas.length} etiqueta(s)\n'
                    '${incoming.campos.values.fold<int>(0, (sum, rows) => sum + rows.length)} campo(s) do Excel\n'
                    '${incoming.modelos.length} modelo(s) de descrição\n\n'
                    'Modelos com o mesmo nome e campos das mesmas etiquetas serão atualizados. '
                    'Os demais cadastros serão preservados. Contatos dos clientes não serão alterados.\n\n'
                    'Revise a importação e clique em Salvar para gravar na sua conta.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(confirmation, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(confirmation, true),
                      child: const Text('Importar'))
                ],
              ));
      if (confirmed != true || !context.mounted) return;
      update(() {
        etiquetasTemp
          ..clear()
          ..addAll(merged.etiquetas);
        camposTemp
          ..clear()
          ..addAll(merged.campos);
        modelosTemp
          ..clear()
          ..addAll(merged.modelos);
        if (!etiquetasTemp.contains(etiquetaConfiguracaoSelecionada)) {
          etiquetaConfiguracaoSelecionada = etiquetasTemp.first;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Importação preparada. Revise e clique em Salvar. Contatos preservados.')));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Não foi possível importar: $error')));
      }
    } finally {
      if (context.mounted) update(() => salvandoConfiguracoes = false);
    }
  }
}
