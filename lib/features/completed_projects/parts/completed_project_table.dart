part of '../completed_projects_screen.dart';

// Organiza a tabela, o estado vazio e os controles de paginação.
extension _CompletedProjectTable on _CompletedProjectsScreenState {
  Widget _buildEmptyState() {
    final bool searching = _searchQuery.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 30,
        vertical: 55,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CoresApp.sucesso.withValues(alpha: 0.12),
                  CoresApp.destaque.withValues(alpha: 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: CoresApp.sucesso.withValues(alpha: 0.20),
              ),
            ),
            child: Icon(
              searching ? Icons.search_off_rounded : Icons.task_alt_rounded,
              color: searching ? CoresApp.textoSecundario : CoresApp.sucesso,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            searching
                ? 'Nenhum resultado encontrado'
                : 'Nenhum trabalho finalizado',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            searching
                ? 'Nenhum trabalho concluído corresponde à pesquisa.'
                : 'Os trabalhos concluídos aparecerão aqui automaticamente.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: CoresApp.textoSecundario,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedProjectsTable(
    List<Map<String, dynamic>> completedProjects,
  ) {
    final bool empty = completedProjects.isEmpty;
    final pages =
        (completedProjects.length / _pageSize).ceil().clamp(1, 100000);
    final currentPage = _page.clamp(0, pages - 1);
    final visible = completedProjects
        .skip(currentPage * _pageSize)
        .take(_pageSize)
        .toList();

    return Container(
      width: double.infinity,
      decoration: _cardDecoration(
        radius: TamanhosApp.raioTabela,
      ),
      child: Column(
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  CoresApp.sucesso,
                  CoresApp.destaque,
                ],
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(
                  TamanhosApp.raioTabela,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(
              16,
              11,
              14,
              10,
            ),
            decoration: BoxDecoration(
              color: CoresDashboard.tabelaCabecalho,
              border: Border(
                bottom: BorderSide(
                  color: CoresDashboard.tabelaBorda,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: CoresApp.sucesso.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: CoresApp.sucesso.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Icon(
                    Icons.task_alt_rounded,
                    color: CoresApp.sucesso,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trabalhos Finalizados',
                        style: TextStyle(
                          color: CoresApp.textoPrincipal,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Histórico de projetos concluídos',
                        style: TextStyle(
                          color: CoresApp.textoSecundario,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: CoresApp.sucesso.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: CoresApp.sucesso.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        color: CoresApp.sucesso,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${completedProjects.length} CONCLUÍDO'
                        '${completedProjects.length == 1 ? '' : 'S'}',
                        style: TextStyle(
                          color: CoresApp.sucesso,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                OutlinedButton.icon(
                    onPressed: () => _exportCompleted(completedProjects),
                    icon: const Icon(Icons.download),
                    label: const Text('Exportar')),
              ],
            ),
          ),
          empty
              ? Center(
                  child: _buildEmptyState(),
                )
              : Expanded(
                  child: Scrollbar(
                    controller: _verticalController,
                    child: SingleChildScrollView(
                      controller: _verticalController,
                      scrollDirection: Axis.vertical,
                      child: Scrollbar(
                        controller: _horizontalController,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: _horizontalController,
                          scrollDirection: Axis.horizontal,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ConstrainedBox(
                                constraints: BoxConstraints(
                                    minWidth:
                                        MediaQuery.sizeOf(context).width - 48),
                                child: DataTable(
                                  showCheckboxColumn: false,
                                  columnSpacing: 18,
                                  horizontalMargin: 10,
                                  headingRowHeight: 46,
                                  dataRowMinHeight: 46,
                                  dataRowMaxHeight: 48,
                                  dividerThickness: 0.35,
                                  headingRowColor: WidgetStateProperty.all(
                                    CoresDashboard.tabelaCabecalho,
                                  ),
                                  dataRowColor: WidgetStateProperty.resolveWith(
                                    (states) {
                                      if (states.contains(
                                        WidgetState.hovered,
                                      )) {
                                        return CoresDashboard.tabelaHover;
                                      }

                                      return null;
                                    },
                                  ),
                                  columns: [
                                    DataColumn(
                                      label: _buildTableHeader('ID'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Nº'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Cliente'),
                                    ),
                                    DataColumn(
                                      label:
                                          _buildTableHeader('Tipo de Serviço'),
                                    ),
                                    DataColumn(
                                      columnWidth: const FixedColumnWidth(180),
                                      label: _buildTableHeader('Informações'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Status'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader(
                                          'Data Início / Fim'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Hs Estimadas'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Líder Prj'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Tipo HS'),
                                    ),
                                    DataColumn(
                                      label: _buildTableHeader('Ações'),
                                    ),
                                  ],
                                  rows: _generateRows(
                                    visible,
                                  ),
                                )),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                Expanded(
                    child: Text(
                        'Total: ${completedProjects.length} projetos finalizados',
                        overflow: TextOverflow.ellipsis)),
                const Text('Itens por pagina: '),
                DropdownButton<int>(
                    value: _pageSize,
                    items: [15, 20]
                        .map((n) =>
                            DropdownMenuItem(value: n, child: Text('$n')))
                        .toList(),
                    onChanged: (n) {
                      if (n != null)
                        _updateCompletedState(() {
                          _pageSize = n;
                          _page = 0;
                        });
                    }),
                IconButton(
                    tooltip: 'Anterior',
                    onPressed: currentPage > 0
                        ? () =>
                            _updateCompletedState(() => _page = currentPage - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left)),
                Text('${currentPage + 1} / $pages'),
                IconButton(
                    tooltip: 'Proxima',
                    onPressed: currentPage + 1 < pages
                        ? () =>
                            _updateCompletedState(() => _page = currentPage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right)),
              ])),
        ],
      ),
    );
  }
}
