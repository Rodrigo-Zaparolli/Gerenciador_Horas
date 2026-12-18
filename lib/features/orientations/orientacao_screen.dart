import 'dart:async';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/platform/orientation_files.dart';
import '../../core/theme/app_appearance.dart';
import '../../shared/widgets/cabecalho.dart';
import 'orientation_content.dart';
import 'orientation_document.dart';
import 'orientation_file_error.dart';
import 'orientation_repository.dart';
import 'orientation_destination.dart';
import 'orientation_destination_dialog.dart';

class OrientacaoScreen extends StatefulWidget {
  const OrientacaoScreen(
      {super.key,
      required this.selectedIndex,
      required this.onSelectTab,
      required String userName,
      this.repository,
      this.showHeader = true});
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final OrientationRepository? repository;
  final bool showHeader;
  @override
  State<OrientacaoScreen> createState() => _OrientacaoScreenState();
}

class _OrientacaoScreenState extends State<OrientacaoScreen> {
  late final OrientationRepository repository;
  final search = TextEditingController();
  final List<OrientationDocument> documents = [];
  String? selected;
  String type = 'Todos', category = 'Todas', order = 'Mais recentes';
  bool loading = true, busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    repository = widget.repository ?? FirebaseOrientationRepository();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await repository.load();
      if (!mounted) return;
      setState(() {
        documents
          ..clear()
          ..addAll(result);
        selected ??= filtered.firstOrNull?.id;
      });
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Não foi possível carregar as orientações. Tente novamente.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  List<OrientationDocument> get filtered {
    final result = documents
        .where((d) =>
            d.matches(search.text) &&
            (category == 'Todas' || category == d.category) &&
            (type == 'Todos' ||
                type == 'Texto' && d.text.trim().isNotEmpty ||
                type == 'Imagem' && d.images.isNotEmpty ||
                type == 'PDF' && d.pdfs.isNotEmpty))
        .toList();
    result.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      if (order == 'A–Z') {
        return orientationSearchKey(a.title)
            .compareTo(orientationSearchKey(b.title));
      }
      if (order == 'Mais anexos') {
        final diff = (b.images.length + b.pdfs.length)
            .compareTo(a.images.length + a.pdfs.length);
        if (diff != 0) return diff;
      }
      final diff = (b.updatedAt ?? DateTime(1970))
          .compareTo(a.updatedAt ?? DateTime(1970));
      return diff == 0 ? a.title.compareTo(b.title) : diff;
    });
    return result;
  }

  Future<void> edit([OrientationDocument? original]) async {
    if (busy) return;
    final draft = original?.copy() ??
        OrientationDocument(
            id: DateTime.now().microsecondsSinceEpoch.toString(), title: '');
    final saved = await showDialog<OrientationDocument>(
        context: context,
        barrierDismissible: true,
        builder: (_) => _OrientationEditor(
            document: draft, repository: repository, isNew: original == null));
    if (!mounted || saved == null) return;
    setState(() {
      final index = documents.indexWhere((d) => d.id == saved.id);
      if (index == -1) {
        documents.add(saved);
      } else {
        documents[index] = saved;
      }
      selected = saved.id;
      search.clear();
      type = 'Todos';
      category = 'Todas';
    });
  }

  Future<void> pin(OrientationDocument item) async {
    setState(() => busy = true);
    final copy = item.copy()..pinned = !item.pinned;
    try {
      await repository.save(copy);
      if (mounted) {
        setState(() =>
            documents[documents.indexWhere((d) => d.id == item.id)] = copy);
      }
    } catch (_) {
      notice('Não foi possível alterar a fixação. Tente novamente.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(OrientationDocument item) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Excluir orientação'),
                content: Text(
                    'Excluir "${item.title}"? Você poderá desfazer por alguns segundos.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Excluir'))
                ]));
    if (confirmed != true || !mounted) return;
    setState(() => busy = true);
    try {
      await repository.delete(item.id);
      if (!mounted) return;
      setState(() {
        documents.removeWhere((d) => d.id == item.id);
        selected = filtered.firstOrNull?.id;
      });
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final snackbar = messenger.showSnackBar(SnackBar(
          duration: const Duration(seconds: 8),
          content: const Text('Orientação excluída.'),
          action: SnackBarAction(
              label: 'Desfazer',
              onPressed: () async {
                try {
                  await repository.save(item);
                  if (mounted) {
                    setState(() {
                      documents.add(item);
                      selected = item.id;
                    });
                  }
                } catch (_) {
                  notice(
                      'Não foi possível restaurar a orientação. Tente novamente.');
                }
              })));
      // Preserve attachments for undo. Files are never deleted ahead of their document.
      unawaited(snackbar.closed.then((reason) async {
        if (reason == SnackBarClosedReason.action) return;
        for (final pdf in item.pdfs) {
          try {
            await repository.removePdf(pdf);
          } catch (e) {
            debugPrint('Falha ao limpar anexo excluído: $e');
          }
        }
      }));
    } catch (_) {
      notice('Não foi possível excluir a orientação.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget surface(Widget child,
          {EdgeInsets padding = const EdgeInsets.all(16)}) =>
      Container(
          padding: padding,
          decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant)),
          child: child);

  Widget highlighted(String text, {TextStyle? style}) {
    final query = orientationSearchKey(search.text.trim());
    final key = orientationSearchKey(text);
    if (query.isEmpty || !key.contains(query) || key.length != text.length) {
      return Text(text, style: style);
    }
    final spans = <TextSpan>[];
    var start = 0;
    for (var index = key.indexOf(query);
        index >= 0;
        index = key.indexOf(query, start)) {
      spans.add(TextSpan(text: text.substring(start, index)));
      spans.add(TextSpan(
          text: text.substring(index, index + query.length),
          style: TextStyle(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold)));
      start = index + query.length;
    }
    spans.add(TextSpan(text: text.substring(start)));
    return Text.rich(TextSpan(
        style: style ?? DefaultTextStyle.of(context).style, children: spans));
  }

  Widget header() {
    final images = documents.fold<int>(0, (n, d) => n + d.images.length);
    final pdfs = documents.fold<int>(0, (n, d) => n + d.pdfs.length);
    return surface(Wrap(
        spacing: 18,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.menu_book_outlined,
              color: Theme.of(context).colorScheme.primary, size: 30),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Orientações',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text('Procedimentos, imagens e documentos em um só lugar.')
          ]),
          Text(
              '${documents.length} orientações  •  $images imagens  •  $pdfs PDFs'),
          FilledButton.icon(
              onPressed: busy ? null : () => edit(),
              icon: const Icon(Icons.add),
              label: const Text('Nova orientação')),
          if (repository is OrientationDestinationRepository)
            OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () => showOrientationDestination(context,
                        repository as OrientationDestinationRepository),
                icon: const Icon(Icons.folder_open),
                label: const Text('Pasta dos PDFs')),
        ]));
  }

  Widget sidebar({required bool compact}) {
    final items = filtered;
    final categories = documents.map((d) => d.category).toSet().toList()
      ..sort();
    final controls =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              hintText: 'Buscar títulos, texto ou PDFs...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(search.clear)))),
      const SizedBox(height: 8),
      Wrap(
          spacing: 5,
          children: ['Todos', 'Texto', 'Imagem', 'PDF']
              .map((value) => ChoiceChip(
                  showCheckmark: false,
                  label: Text(value),
                  selected: value == type,
                  onSelected: (_) => setState(() => type = value)))
              .toList()),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
          key: ValueKey('category-$category'),
          initialValue: category,
          isExpanded: true,
          decoration:
              const InputDecoration(labelText: 'Categoria', isDense: true),
          items: ['Todas', ...categories.where((c) => c != 'Todas')]
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (value) => setState(() => category = value ?? 'Todas')),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
          initialValue: order,
          isExpanded: true,
          decoration:
              const InputDecoration(labelText: 'Ordenação', isDense: true),
          items: ['Mais recentes', 'A–Z', 'Mais anexos']
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (value) =>
              setState(() => order = value ?? 'Mais recentes')),
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text('${items.length} resultados')),
    ]);
    final list = ListView.separated(
        key: const ValueKey('orientation-list'),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final d = items[index];
          final selectedItem = d.id == selected;
          return Material(
              color: selectedItem
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                  key: ValueKey('orientation-${d.id}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => selected = d.id),
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              if (d.pinned)
                                const Padding(
                                    padding: EdgeInsets.only(right: 6),
                                    child: Icon(Icons.star, size: 16)),
                              Expanded(
                                  child: highlighted(d.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)))
                            ]),
                            const SizedBox(height: 5),
                            Text('${d.category} • ${_date(d.updatedAt)}',
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 6),
                            Wrap(spacing: 5, children: [
                              if (d.text.trim().isNotEmpty) const _Tag('Texto'),
                              if (d.images.isNotEmpty)
                                _Tag('${d.images.length} img'),
                              if (d.pdfs.isNotEmpty)
                                _Tag('${d.pdfs.length} PDF')
                            ]),
                            if (search.text.trim().isNotEmpty &&
                                !orientationSearchKey(d.title).contains(
                                    orientationSearchKey(search.text.trim())))
                              Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: highlighted(_matchSnippet(d))),
                          ]))));
        });
    return surface(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      controls,
      Expanded(
          child: items.isEmpty
              ? const Center(child: Text('Nenhuma orientação encontrada.'))
              : list)
    ]));
  }

  String _matchSnippet(OrientationDocument d) {
    final source = [d.text, ...d.pdfs.map((p) => p.name)].firstWhere(
        (text) => orientationSearchKey(text)
            .contains(orientationSearchKey(search.text.trim())),
        orElse: () => '');
    final index = orientationSearchKey(source)
        .indexOf(orientationSearchKey(search.text.trim()));
    final start = index > 25 ? index - 25 : 0;
    final end = (start + 100).clamp(0, source.length);
    return '${start > 0 ? '…' : ''}${source.substring(start, end)}${end < source.length ? '…' : ''}';
  }

  Widget detail() {
    final item = documents.where((d) => d.id == selected).firstOrNull;
    if (item == null) {
      return surface(const Center(child: Text('Selecione uma orientação')));
    }
    return surface(_OrientationDetail(
        key: ValueKey('${item.id}-${item.updatedAt}-${item.pinned}'),
        document: item,
        repository: repository,
        highlight: highlighted,
        busy: busy,
        onEdit: () => edit(item),
        onDelete: () => remove(item),
        onPin: () => pin(item),
        onCopy: () async {
          try {
            await Clipboard.setData(ClipboardData(text: item.text));
            notice('Texto copiado.');
          } catch (_) {
            notice(
                'Não foi possível copiar o texto. Permita o acesso à área de transferência.');
          }
        }));
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: widget.showHeader
            ? PreferredSize(
                preferredSize: const Size.fromHeight(68),
                child: Cabecalho(
                    selectedIndex: widget.selectedIndex,
                    onSelectTab: widget.onSelectTab,
                    searchQuery: '',
                    onSearchChanged: (_) {},
                    userName: ''))
            : null,
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(builder: (context, constraints) {
                  if (error != null) {
                    return Center(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                          Text(error!),
                          TextButton(
                              onPressed: load,
                              child: const Text('Tentar novamente'))
                        ]));
                  }
                  if (constraints.maxWidth <= 900) {
                    return SingleChildScrollView(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          header(),
                          const SizedBox(height: 12),
                          SizedBox(height: 480, child: sidebar(compact: true)),
                          const SizedBox(height: 12),
                          SizedBox(height: 700, child: detail()),
                          const SizedBox(height: 12),
                          const Text(
                              'Revise as orientações quando o processo mudar.')
                        ]));
                  }
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header(),
                        const SizedBox(height: 12),
                        Expanded(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              SizedBox(
                                  width: 340, child: sidebar(compact: false)),
                              const SizedBox(width: 14),
                              Expanded(child: detail())
                            ])),
                        const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Text(
                                'Revise as orientações quando o processo mudar.'))
                      ]);
                })));
  }
}

String _date(DateTime? value) => value == null
    ? 'Sem data anterior'
    : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
Uint8List _image(String value) => base64Decode(
    value.contains(',') ? value.substring(value.indexOf(',') + 1) : value);

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall));
}

class _OrientationDetail extends StatelessWidget {
  const _OrientationDetail(
      {super.key,
      required this.document,
      required this.repository,
      required this.highlight,
      required this.onEdit,
      required this.onDelete,
      required this.onPin,
      required this.onCopy,
      required this.busy});
  final OrientationDocument document;
  final OrientationRepository repository;
  final Widget Function(String, {TextStyle? style}) highlight;
  final VoidCallback onEdit, onDelete, onPin, onCopy;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final d = document;
    return DefaultTabController(
        length: 3,
        initialIndex: d.text.trim().isEmpty
            ? (d.images.isEmpty && d.pdfs.isNotEmpty
                ? 2
                : d.images.isNotEmpty
                    ? 1
                    : 0)
            : 0,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          highlight(d.title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('${d.category} • Atualização: ${_date(d.updatedAt)}'),
          Wrap(spacing: 6, children: [
            TextButton.icon(
                onPressed: d.text.isEmpty ? null : onCopy,
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copiar texto')),
            TextButton.icon(
                onPressed: busy ? null : onPin,
                icon: Icon(d.pinned ? Icons.star : Icons.star_border, size: 18),
                label: Text(d.pinned ? 'Desafixar' : 'Fixar')),
            TextButton.icon(
                onPressed: busy ? null : onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar')),
            TextButton.icon(
                onPressed: busy ? null : onDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Excluir'))
          ]),
          TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            const Tab(text: 'Texto'),
            Tab(text: 'Imagens (${d.images.length})'),
            Tab(text: 'PDFs (${d.pdfs.length})')
          ]),
          Expanded(
              child: TabBarView(children: [
            SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SelectionArea(
                    child: d.text.trim().isEmpty
                        ? const Text('Esta orientação não possui texto.')
                        : highlight(d.text))),
            ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 16),
                itemCount: d.images.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  try {
                    return InteractiveViewer(
                        child: Image.memory(_image(d.images[index]),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Text(
                                'Não foi possível exibir esta imagem.')));
                  } catch (_) {
                    return const Text('Não foi possível exibir esta imagem.');
                  }
                }),
            _PdfPanel(
                pdfs: d.pdfs, repository: repository, highlight: highlight),
          ])),
        ]));
  }
}

class _PdfPanel extends StatefulWidget {
  const _PdfPanel(
      {required this.pdfs, required this.repository, required this.highlight});
  final List<OrientationPdf> pdfs;
  final OrientationRepository repository;
  final Widget Function(String, {TextStyle? style}) highlight;
  @override
  State<_PdfPanel> createState() => _PdfPanelState();
}

class _PdfPanelState extends State<_PdfPanel> {
  int index = 0;
  Future<Uint8List>? content;
  @override
  void initState() {
    super.initState();
    read();
  }

  void read() {
    if (widget.pdfs.isNotEmpty) {
      content = widget.repository.readPdf(widget.pdfs[index]);
    }
  }

  Future<void> open({bool download = false}) async {
    final pdf = widget.pdfs[index];
    final pendingContent = content!;
    try {
      final bytes = await pendingContent;
      await openOrientationPdf(bytes, pdf.name, download: download);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Não foi possível abrir o PDF. Tente novamente.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pdfs.isEmpty) {
      return const Center(child: Text('Nenhum PDF anexado.'));
    }
    final pdf = widget.pdfs[index];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.pdfs.length > 1)
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: DropdownButtonFormField<int>(
                initialValue: index,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Arquivo PDF'),
                items: List.generate(
                    widget.pdfs.length,
                    (i) => DropdownMenuItem(
                        value: i,
                        child: widget.highlight(widget.pdfs[i].name))),
                onChanged: (value) => setState(() {
                      index = value ?? 0;
                      read();
                    }))),
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                widget.highlight(pdf.name),
                Text(
                    '${(pdf.size / 1024).toStringAsFixed(0)} KB${pdf.pages == null ? '' : ' • ${pdf.pages} páginas'}'),
                TextButton.icon(
                    onPressed: () => open(download: true),
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Baixar')),
                TextButton.icon(
                    onPressed: () => open(),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Abrir em nova aba'))
              ])),
      Expanded(
          child: FutureBuilder<Uint8List>(
              future: content,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Não foi possível carregar o PDF.'),
                    Text(orientationFileError(snapshot.error!, pdf.name)),
                    TextButton(
                        onPressed: () => setState(read),
                        child: const Text('Tentar novamente')),
                    if (pdf.isSharePoint &&
                        widget.repository is OrientationDestinationRepository)
                      TextButton.icon(
                          icon: const Icon(Icons.folder_open),
                          label:
                              const Text('Vincular pasta deste PDF neste PC'),
                          onPressed: () async {
                            try {
                              final bound = await (widget.repository
                                      as OrientationDestinationRepository)
                                  .bindPdfDestination(pdf);
                              if (bound && mounted) setState(read);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(orientationFileError(
                                            e, pdf.name))));
                              }
                            }
                          }),
                  ]));
                }
                if (snapshot.connectionState != ConnectionState.done ||
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return OrientationPdfView(
                    key: ValueKey(pdf.reference), bytes: snapshot.data!);
              })),
    ]);
  }
}

class _OrientationEditor extends StatefulWidget {
  const _OrientationEditor(
      {required this.document, required this.repository, required this.isNew});
  final OrientationDocument document;
  final OrientationRepository repository;
  final bool isNew;
  @override
  State<_OrientationEditor> createState() => _OrientationEditorState();
}

class _OrientationEditorState extends State<_OrientationEditor> {
  late final title = TextEditingController(text: widget.document.title);
  late final text = TextEditingController(text: widget.document.text);
  late final category = TextEditingController(text: widget.document.category);
  final List<OrientationPdf> uploaded = [], removed = [];
  int pending = 0;
  bool saving = false;
  String? error;
  bool committed = false;
  OrientationDocument get draft => widget.document;
  @override
  void dispose() {
    title.dispose();
    text.dispose();
    category.dispose();
    if (!committed) {
      for (final pdf in uploaded) {
        unawaited(widget.repository.removePdf(pdf).catchError((_) {}));
      }
    }
    super.dispose();
  }

  Future<void> addFile(String name, String mime, Uint8List bytes) async {
    if (!mounted || saving) return;
    setState(() {
      pending++;
    });
    try {
      if (name.toLowerCase().endsWith('.pdf')) {
        validateOrientationPdf(name, bytes, mimeType: mime);
        final pdf = await widget.repository.uploadPdf(draft.id, name, bytes);
        if (!mounted) {
          await widget.repository.removePdf(pdf);
          return;
        }
        setState(() {
          uploaded.add(pdf);
          draft.pdfs.add(pdf);
        });
      } else {
        final ext = name.split('.').last.toLowerCase();
        if (!['png', 'jpg', 'jpeg', 'webp'].contains(ext) ||
            mime.isNotEmpty && !mime.startsWith('image/')) {
          throw const FormatException(
              'Escolha imagens PNG, JPEG, WebP ou arquivos PDF.');
        }
        if (bytes.length > 700 * 1024) {
          throw FormatException(
              '"$name" é muito grande para as imagens deste cadastro. Reduza para até 700 KB.');
        }
        setState(() => draft.images.add(
            'data:image/${ext == 'jpg' ? 'jpeg' : ext};base64,${base64Encode(bytes)}'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = orientationFileError(e, name));
      }
    } finally {
      if (mounted) setState(() => pending--);
    }
  }

  Future<void> pick() async {
    setState(() => error = null);
    try {
      final result = await FilePicker.platform.pickFiles(
          allowMultiple: true,
          withData: true,
          type: FileType.custom,
          allowedExtensions: ['png', 'jpg', 'jpeg', 'webp', 'pdf']);
      if (result == null || !mounted) return;
      for (final file in result.files) {
        if (file.bytes == null) {
          setState(() => error = 'Não foi possível ler "${file.name}".');
          continue;
        }
        await addFile(
            file.name,
            file.extension?.toLowerCase() == 'pdf' ? 'application/pdf' : '',
            file.bytes!);
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            error = 'Não foi possível escolher os arquivos. Tente novamente.');
      }
    }
  }

  Future<void> save() async {
    if (pending != 0 || saving) return;
    if (title.text.trim().isEmpty) {
      setState(() => error = 'Informe o título da orientação.');
      return;
    }
    draft
      ..title = title.text.trim()
      ..text = text.text
      ..category = category.text.trim().isEmpty ? 'Geral' : category.text.trim()
      ..updatedAt = DateTime.now();
    // Images retain their legacy format. Fail clearly before Firestore's 1 MiB limit.
    if (utf8.encode(jsonEncode(draft.toJson())).length > 950 * 1024) {
      setState(() => error =
          'Texto e imagens ultrapassam o limite deste cadastro. Reduza as imagens ou use um PDF.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.repository.save(draft);
      committed = true;
      for (final pdf in removed) {
        unawaited(widget.repository.removePdf(pdf).catchError((_) {}));
      }
      if (mounted) {
        setState(() => saving = false);
        Navigator.pop(context, draft);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error =
              'Não foi possível salvar. Seus ajustes continuam aqui; tente novamente.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !saving && pending == 0,
      child: Dialog(
          insetPadding: const EdgeInsets.all(20),
          child: SizedBox(
              width: 980,
              height: 760,
              child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        Row(children: [
                          Expanded(
                              child: Text(
                                  widget.isNew
                                      ? 'Nova orientação'
                                      : 'Editar orientação',
                                  style:
                                      Theme.of(context).textTheme.titleLarge)),
                          IconButton(
                              tooltip: 'Fechar',
                              onPressed: saving || pending > 0
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(Icons.close))
                        ]),
                        const SizedBox(height: 12),
                        TextField(
                            controller: title,
                            enabled: !saving,
                            decoration:
                                const InputDecoration(labelText: 'Título')),
                        const SizedBox(height: 10),
                        TextField(
                            controller: category,
                            enabled: !saving,
                            decoration:
                                const InputDecoration(labelText: 'Categoria')),
                        const SizedBox(height: 10),
                        OrientationDropZone(
                            maxFileBytes: orientationPdfMaxBytes,
                            onFile: addFile,
                            onError: (message) {
                              if (mounted) setState(() => error = message);
                            }),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                                onPressed: saving || pending > 0 ? null : pick,
                                icon: const Icon(Icons.attach_file),
                                label: Text(pending > 0
                                    ? 'Anexando arquivos...'
                                    : 'Escolher arquivos'))),
                        if (widget.repository
                            is OrientationDestinationRepository)
                          Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                  icon: const Icon(Icons.folder_open),
                                  label: const Text('Pasta dos PDFs'),
                                  onPressed: saving || pending > 0
                                      ? null
                                      : () async {
                                          await showOrientationDestination(
                                              context,
                                              widget.repository
                                                  as OrientationDestinationRepository);
                                          if (mounted) {
                                            setState(() => error = null);
                                          }
                                        })),
                        if (draft.pdfs.isNotEmpty)
                          ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 110),
                              child: ListView(
                                  shrinkWrap: true,
                                  children: draft.pdfs
                                      .map((pdf) => ListTile(
                                          dense: true,
                                          leading: const Icon(
                                              Icons.picture_as_pdf_outlined),
                                          title: Text(pdf.name),
                                          subtitle: Text(
                                              '${(pdf.size / 1024).round()} KB'),
                                          trailing: IconButton(
                                              tooltip: 'Remover ${pdf.name}',
                                              onPressed: saving || pending > 0
                                                  ? null
                                                  : () => setState(() {
                                                        draft.pdfs.remove(pdf);
                                                        removed.add(pdf);
                                                      }),
                                              icon: const Icon(Icons.close))))
                                      .toList())),
                        SizedBox(
                            height: 320,
                            child: OrientationContent(
                                controller: text,
                                images: draft.images,
                                onPasteImage: (bytes) =>
                                    addFile('imagem.png', 'image/png', bytes),
                                onRemoveImage: (index) {
                                  if (!saving) {
                                    setState(
                                        () => draft.images.removeAt(index));
                                  }
                                },
                                onOpenImage: (image) => showDialog<void>(
                                    context: context,
                                    builder: (context) => Dialog(
                                            child: Stack(children: [
                                          InteractiveViewer(
                                              child:
                                                  Image.memory(_image(image))),
                                          Positioned(
                                              top: 0,
                                              right: 0,
                                              child: IconButton(
                                                  tooltip: 'Fechar imagem',
                                                  icon: const Icon(Icons.close),
                                                  onPressed: () =>
                                                      Navigator.pop(context)))
                                        ]))))),
                        if (error != null)
                          Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(error!,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error))),
                        const SizedBox(height: 10),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                  onPressed: saving || pending > 0
                                      ? null
                                      : () => Navigator.pop(context),
                                  child: const Text('Cancelar')),
                              const SizedBox(width: 8),
                              FilledButton(
                                  onPressed:
                                      saving || pending > 0 ? null : save,
                                  child:
                                      Text(saving ? 'Salvando...' : 'Salvar'))
                            ]),
                      ]))))));
}
