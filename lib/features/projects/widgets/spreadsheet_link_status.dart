import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart';
import '../../../data/services/spreadsheet_link_service.dart';

/// Mostra se a planilha vinculada está acessível e permite procurá-la na pasta
/// do projeto. Só aparece quando há um vínculo local (ou uma pasta para procurar).
class SpreadsheetLinkStatusBar extends StatefulWidget {
  const SpreadsheetLinkStatusBar(
      {super.key,
      required this.excelController,
      required this.folderController,
      required this.projectId,
      this.service});
  final TextEditingController excelController;
  final TextEditingController folderController;

  /// Número da solicitação, usado para achar a planilha pelo nome do arquivo.
  final String Function() projectId;
  final SpreadsheetLinkService? service;

  @override
  State<SpreadsheetLinkStatusBar> createState() =>
      _SpreadsheetLinkStatusBarState();
}

class _SpreadsheetLinkStatusBarState extends State<SpreadsheetLinkStatusBar> {
  late final SpreadsheetLinkService _service =
      widget.service ?? SpreadsheetLinkService();
  SpreadsheetLinkStatus? _status;
  bool _checking = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.excelController.addListener(_changed);
    widget.folderController.addListener(_changed);
    _refresh(initial: true);
  }

  @override
  void dispose() {
    widget.excelController.removeListener(_changed);
    widget.folderController.removeListener(_changed);
    super.dispose();
  }

  String? _lastExcel;
  void _changed() {
    final excel = widget.excelController.text;
    if (excel != _lastExcel) _refresh();
    if (mounted) setState(() {});
  }

  Future<void> _refresh({bool initial = false}) async {
    final reference = widget.excelController.text.trim();
    _lastExcel = widget.excelController.text;
    final generation = ++_generation;
    void update(VoidCallback change) => initial ? change() : setState(change);
    if (!SpreadsheetLinkService.isDesktopFile(reference)) {
      if (mounted) update(() => _status = null);
      return;
    }
    update(() => _checking = true);
    final status = await _service.status(reference, projectId: widget.projectId());
    if (!mounted || generation != _generation) return;
    setState(() {
      _status = status;
      _checking = false;
    });
  }

  bool get _hasFolder =>
      SpreadsheetLinkService.isDesktopFolder(widget.folderController.text.trim());
  bool get _hasFile =>
      SpreadsheetLinkService.isDesktopFile(widget.excelController.text.trim());

  Future<void> _search() async {
    final folder = widget.folderController.text.trim();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final candidates = await _service.discover(folder,
        requestNumber: widget.projectId(), projectId: widget.projectId());
    if (!mounted) return;
    if (candidates == null) {
      messenger?.showSnackBar(const SnackBar(
          content: Text(
              'Não foi possível procurar na pasta do projeto. Atualize a integração local ou confira o vínculo da pasta.')));
      return;
    }
    final chosen = await showDialog<String>(
        context: context,
        builder: (_) => _CandidatesDialog(candidates: candidates));
    if (chosen == null || !mounted) return;
    try {
      final reference = await _service.link(folder, chosen);
      if (!mounted) return;
      widget.excelController.text = reference;
      messenger?.showSnackBar(SnackBar(
          content: Text(
              'Planilha vinculada: $chosen. Salve o projeto para manter o vínculo.')));
    } catch (error) {
      messenger?.showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Color _color(SpreadsheetLinkState state) => switch (state) {
        SpreadsheetLinkState.ok => AppPalette.success,
        SpreadsheetLinkState.inUse ||
        SpreadsheetLinkState.onlineOnly ||
        SpreadsheetLinkState.unavailable =>
          AppPalette.warning,
        _ => AppPalette.danger,
      };

  IconData _icon(SpreadsheetLinkState state) => switch (state) {
        SpreadsheetLinkState.ok => Icons.check_circle_outline,
        SpreadsheetLinkState.inUse => Icons.lock_outline,
        SpreadsheetLinkState.onlineOnly => Icons.cloud_outlined,
        SpreadsheetLinkState.unavailable => Icons.help_outline,
        _ => Icons.link_off,
      };

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final canSearch = _hasFolder &&
        (!_hasFile || (status?.state.canRelink ?? false));
    if (status == null && !_checking && !canSearch) {
      return const SizedBox.shrink();
    }
    final color = status == null ? AppPalette.secondary : _color(status.state);
    return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(
            key: const ValueKey('spreadsheet-link-status'),
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (_checking && status == null)
                const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else if (status != null)
                Icon(_icon(status.state), size: 16, color: color),
              if (status != null)
                Text(status.label,
                    key: const ValueKey('spreadsheet-link-label'),
                    style: TextStyle(color: color, fontSize: 12)),
              if (_hasFile)
                IconButton(
                    key: const ValueKey('spreadsheet-link-refresh'),
                    tooltip: 'Verificar novamente',
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    onPressed: _checking ? null : _refresh,
                    icon: const Icon(Icons.refresh)),
              if (canSearch)
                TextButton.icon(
                    key: const ValueKey('spreadsheet-link-search'),
                    onPressed: _search,
                    icon: const Icon(Icons.search, size: 16),
                    label: const Text('Procurar na pasta do projeto')),
            ]));
  }
}

class _CandidatesDialog extends StatelessWidget {
  const _CandidatesDialog({required this.candidates});
  final List<WorkbookCandidate> candidates;

  String _size(int bytes) => bytes >= 1048576
      ? '${(bytes / 1048576).toStringAsFixed(1)} MB'
      : '${(bytes / 1024).ceil()} KB';

  String _date(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year}';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Planilhas na pasta do projeto'),
        content: SizedBox(
            width: 520,
            child: candidates.isEmpty
                ? const Text('Nenhuma planilha do Excel foi encontrada nesta pasta.')
                : ListView(shrinkWrap: true, children: [
                    for (final item in candidates)
                      ListTile(
                          key: ValueKey('candidate-${item.name}'),
                          dense: true,
                          leading: Icon(
                              item.isLikely
                                  ? Icons.star_outline
                                  : Icons.table_chart_outlined,
                              color: item.isLikely ? AppPalette.warning : null),
                          title: Text(item.name),
                          subtitle: Text([
                            if (item.isLikely) 'Provável',
                            _size(item.size),
                            _date(item.modified)
                          ].where((part) => part.isNotEmpty).join(' · ')),
                          onTap: () => Navigator.pop(context, item.name)),
                  ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))
        ],
      );
}
