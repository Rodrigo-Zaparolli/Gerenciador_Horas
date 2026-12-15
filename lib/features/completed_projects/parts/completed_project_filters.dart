part of '../completed_projects_screen.dart';

// Aplica os controles de busca, serviço, líder e período ao estado da tela.
extension _CompletedProjectFilters on _CompletedProjectsScreenState {
  Widget _buildFilters(List<Map<String, dynamic>> projects) {
    Widget menu(String label, String field, String? selected,
        ValueChanged<String?> change) {
      final values = projects
          .map((p) => p[field]?.toString() ?? '')
          .where((v) => v.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      return PopupMenuButton<String>(
          tooltip: label,
          onSelected: (value) => _updateCompletedState(() {
                change(value.isEmpty ? null : value);
                _page = 0;
              }),
          itemBuilder: (_) => [
                PopupMenuItem(value: '', child: Text('Todos - $label')),
                for (final value in values)
                  PopupMenuItem(value: value, child: Text(value))
              ],
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: AppVisuals.panel(radius: 12),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(selected ?? label),
                const SizedBox(width: 10),
                const Icon(Icons.expand_more, size: 18)
              ])));
    }

    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: LayoutBuilder(builder: (context, c) {
          final controls = Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                    onPressed: () async {
                      final range = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          initialDateRange: _periodFilter);
                      if (range != null && mounted)
                        _updateCompletedState(() {
                          _periodFilter = range;
                          _page = 0;
                        });
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(_periodFilter == null
                        ? 'Per\u00edodo'
                        : '${_formatDate(_periodFilter!.start)} - ${_formatDate(_periodFilter!.end)}')),
                menu('Tipo de Servi\u00e7o', 'serviceType', _serviceFilter,
                    (v) => _serviceFilter = v),
                menu('L\u00edder', 'leader', _leaderFilter,
                    (v) => _leaderFilter = v),
                TextButton.icon(
                    onPressed: () => _updateCompletedState(() {
                          _searchQuery = '';
                          _serviceFilter = null;
                          _leaderFilter = null;
                          _periodFilter = null;
                          _page = 0;
                        }),
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Limpar')),
              ]);
          if (c.maxWidth < 1100)
            return Column(children: [
              _buildHeaderSearch(),
              const SizedBox(height: 8),
              controls
            ]);
          return Row(children: [
            Expanded(child: _buildHeaderSearch()),
            const SizedBox(width: 16),
            controls
          ]);
        }));
  }

  Widget _buildHeaderSearch() {
    return TextField(
      onChanged: (value) {
        _updateCompletedState(() {
          _searchQuery = value;
          _page = 0;
        });
      },
      style: TextStyle(
        color: CoresApp.textoPrincipal,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: 'Buscar por ID, cliente, serviço, líder ou etapa...',
        hintStyle: TextStyle(
          color: CoresApp.textoSecundario.withValues(alpha: 0.45),
          fontSize: 14,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: CoresApp.destaque,
          size: 18,
        ),
        suffixIcon: _searchQuery.trim().isNotEmpty
            ? IconButton(
                tooltip: 'Limpar pesquisa',
                onPressed: () {
                  _updateCompletedState(() {
                    _searchQuery = '';
                  });
                },
                icon: Icon(
                  Icons.close_rounded,
                  color: CoresApp.textoSecundario,
                  size: 16,
                ),
              )
            : null,
        filled: true,
        fillColor: CoresTelas.campoFormulario,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(
            color: CoresApp.bordaSuave,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(
            color: CoresApp.destaque,
            width: 1.2,
          ),
        ),
      ),
    );
  }
}
