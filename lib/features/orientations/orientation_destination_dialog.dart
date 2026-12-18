import 'package:flutter/material.dart';
import 'orientation_destination.dart';
import 'orientation_file_error.dart';

Future<void> showOrientationDestination(
        BuildContext context, OrientationDestinationRepository repository) =>
    showDialog<void>(
        context: context,
        builder: (_) => _DestinationDialog(repository: repository));

class _DestinationDialog extends StatefulWidget {
  const _DestinationDialog({required this.repository});
  final OrientationDestinationRepository repository;
  @override
  State<_DestinationDialog> createState() => _DestinationDialogState();
}

class _DestinationDialogState extends State<_DestinationDialog> {
  final link = TextEditingController();
  bool loading = true, saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    link.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final destination = await widget.repository.loadDestination();
      if (mounted) link.text = destination?.sharepointUrl ?? '';
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Não foi possível carregar sua configuração. Confira a conexão e tente novamente.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> configure() async {
    try {
      canonicalOrientationSharePointUrl(link.text);
    } catch (e) {
      setState(() => error = e.toString());
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final saved = await widget.repository.configureDestination(link.text);
      if (!mounted) return;
      setState(() => saving = false);
      if (saved != null) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Pasta dos PDFs configurada para sua conta neste computador.')));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = orientationFileError(e, 'configuração');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !saving,
      child: AlertDialog(
          title: const Text('Pasta dos PDFs'),
          content: SizedBox(
              width: 580,
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    const Text(
                        'Cada usuário tem seu próprio destino. Informe sua pasta no SharePoint e selecione a cópia sincronizada pelo OneDrive neste computador.'),
                    const SizedBox(height: 16),
                    TextField(
                        key: const ValueKey('orientation-sharepoint-url'),
                        controller: link,
                        enabled: !loading && !saving,
                        decoration: const InputDecoration(
                            labelText: 'Link da sua pasta no SharePoint',
                            hintText: 'https://suaempresa.sharepoint.com/...')),
                    const SizedBox(height: 12),
                    const Text(
                        'A integração cria uma subpasta Orientacoes para os PDFs. Em outro PC, selecione a mesma pasta sincronizada, mesmo que o caminho local seja diferente.'),
                    const SizedBox(height: 12),
                    const Text(
                        'O OneDrive precisa estar sincronizando. Os arquivos ficam disponíveis nos outros computadores depois da sincronização. Alterar o destino não move os PDFs existentes.'),
                    if (loading || saving)
                      const Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: LinearProgressIndicator()),
                    if (error != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error))),
                  ]))),
          actions: [
            TextButton(
                onPressed: saving ? null : () => Navigator.pop(context),
                child: const Text('Cancelar')),
            FilledButton.icon(
                onPressed: loading || saving ? null : configure,
                icon: const Icon(Icons.folder_open),
                label: Text(saving
                    ? 'Aguardando seleção...'
                    : 'Selecionar pasta sincronizada e salvar'))
          ]));
}
