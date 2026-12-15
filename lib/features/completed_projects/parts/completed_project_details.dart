part of '../completed_projects_screen.dart';

// Consulta os detalhes e os apontamentos do projeto finalizado.
extension _CompletedProjectDetails on _CompletedProjectsScreenState {
  void _viewProject(
    Map<String, dynamic> project,
  ) {
    final id = project['id']?.toString() ?? '-';
    final client = project['client']?.toString() ?? '-';
    final serviceType = project['serviceType']?.toString() ?? '-';
    final leader = project['leader']?.toString() ?? '-';
    final estimatedHours = project['estimatedHours']?.toString() ?? '00:00';

    final startDate = _parseDate(
      project['startDate'],
    );

    final finalizedAt = completedProjectEndDate(project, _parseDate);

    final subTasks = _getSubTasks(project);

    final excelLink = _stringValue(
      project,
      'excelLink',
    );

    final folderPath = _stringValue(
      project,
      'folderPath',
    );

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || id.trim().isEmpty || id == '-') {
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        final screenHeight = MediaQuery.of(dialogContext).size.height;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 20,
          ),
          child: SizedBox(
            width: 980,
            height: screenHeight > 900 ? 850 : screenHeight - 40,
            child: Container(
              decoration: BoxDecoration(
                color: CoresDashboard.tabelaFundo,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: CoresDashboard.tabelaBorda,
                ),
                boxShadow: [
                  BoxShadow(
                    color: CoresApp.overlay.withValues(alpha: 0.35),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  children: [
                    // ==================================================
                    // CABEÇALHO
                    // ==================================================

                    Container(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        16,
                        12,
                        16,
                      ),
                      decoration: BoxDecoration(
                        color: CoresDashboard.tabelaCabecalho,
                        border: Border(
                          bottom: BorderSide(
                            color: CoresDashboard.tabelaBorda,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  CoresApp.sucesso.withValues(alpha: 0.14),
                                  CoresApp.destaque.withValues(alpha: 0.07),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: CoresApp.sucesso.withValues(alpha: 0.20),
                              ),
                            ),
                            child: Icon(
                              Icons.task_alt_rounded,
                              color: CoresApp.sucesso,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Trabalho finalizado',
                                  style: TextStyle(
                                    color: CoresApp.textoPrincipal,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Projeto $id • Histórico concluído',
                                  style: TextStyle(
                                    color: CoresApp.textoSecundario,
                                    fontSize: 10.5,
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
                                color: CoresApp.sucesso.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: CoresApp.sucesso,
                                  size: 13,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'FINALIZADO',
                                  style: TextStyle(
                                    color: CoresApp.sucesso,
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          IconButton(
                            tooltip: 'Fechar',
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              color: CoresApp.textoSecundario,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ==================================================
                    // CONTEÚDO
                    //
                    // O ponto importante da correção:
                    // o StreamBuilder fica dentro do conteúdo principal,
                    // mas a rolagem fica em um único ListView.
                    // ==================================================

                    Expanded(
                      child: StreamBuilder<List<TimeLog>>(
                        stream: _timeLogStore.streamProjectTimeLogs(
                          user.uid,
                          id,
                        ),
                        builder: (context, snapshot) {
                          AppAppearance.watch(context);
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !snapshot.hasData) {
                            return Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: CoresApp.destaque,
                              ),
                            );
                          }

                          if (snapshot.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(25),
                                child: Text(
                                  'Não foi possível carregar os horários:\n'
                                  '${snapshot.error}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: CoresApp.erro,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            );
                          }

                          final logs = snapshot.data ?? <TimeLog>[];

                          final registeredCount =
                              logs.where((log) => log.isRegistered).length;

                          return ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              // ==================================================
                              // INFORMAÇÕES PRINCIPAIS
                              // ==================================================

                              LayoutBuilder(
                                builder: (context, constraints) {
                                  AppAppearance.watch(context);
                                  if (constraints.maxWidth < 650) {
                                    return Column(
                                      children: [
                                        _buildInfoCard(
                                          icon: Icons.business_rounded,
                                          title: 'Cliente',
                                          value: client,
                                        ),
                                        const SizedBox(height: 10),
                                        _buildInfoCard(
                                          icon: Icons.work_outline_rounded,
                                          title: 'Tipo de Serviço',
                                          value: serviceType,
                                        ),
                                        const SizedBox(height: 10),
                                        _buildInfoCard(
                                          icon: Icons.person_outline_rounded,
                                          title: 'Líder',
                                          value: leader,
                                        ),
                                      ],
                                    );
                                  }

                                  return Row(
                                    children: [
                                      Expanded(
                                        child: _buildInfoCard(
                                          icon: Icons.business_rounded,
                                          title: 'Cliente',
                                          value: client,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildInfoCard(
                                          icon: Icons.work_outline_rounded,
                                          title: 'Tipo de Serviço',
                                          value: serviceType,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildInfoCard(
                                          icon: Icons.person_outline_rounded,
                                          title: 'Líder',
                                          value: leader,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),

                              const SizedBox(height: 10),

                              LayoutBuilder(
                                builder: (context, constraints) {
                                  AppAppearance.watch(context);
                                  if (constraints.maxWidth < 650) {
                                    return Column(
                                      children: [
                                        _buildInfoCard(
                                          icon: Icons.schedule_rounded,
                                          title: 'Horas Estimadas',
                                          value: estimatedHours,
                                        ),
                                        const SizedBox(height: 10),
                                        _buildInfoCard(
                                          icon: Icons.calendar_today_rounded,
                                          title: 'Data de Início',
                                          value: _formatDate(startDate),
                                        ),
                                        const SizedBox(height: 10),
                                        _buildInfoCard(
                                          icon: Icons.event_available_rounded,
                                          title: 'Finalizado em',
                                          value: _formatDate(
                                            finalizedAt,
                                          ),
                                        ),
                                      ],
                                    );
                                  }

                                  return Row(
                                    children: [
                                      Expanded(
                                        child: _buildInfoCard(
                                          icon: Icons.schedule_rounded,
                                          title: 'Horas Estimadas',
                                          value: estimatedHours,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildInfoCard(
                                          icon: Icons.calendar_today_rounded,
                                          title: 'Data de Início',
                                          value: _formatDate(startDate),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildInfoCard(
                                          icon: Icons.event_available_rounded,
                                          title: 'Finalizado em',
                                          value: _formatDate(
                                            finalizedAt,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),

                              // ==================================================
                              // STATUS
                              // ==================================================

                              const SizedBox(height: 18),

                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      CoresApp.sucesso.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: CoresApp.sucesso
                                        .withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: CoresApp.sucesso,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'TRAB_FIM',
                                      style: TextStyle(
                                        color: CoresApp.sucesso,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${subTasks.length} etapa(s)',
                                      style: TextStyle(
                                        color: CoresApp.textoSecundario,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),
                              CompletedProjectSummaryCard(
                                summary: CompletedHoursSummary.calculate(
                                  projectId: id,
                                  estimatedHours: estimatedHours,
                                  tasks: subTasks,
                                  logs: logs,
                                  parseMinutes: _timeToMinutes,
                                  logMinutes: _getLogMinutes,
                                ),
                              ),

                              // ==================================================
                              // HORAS TRABALHADAS
                              // ==================================================

                              const SizedBox(height: 18),

                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: CoresApp.destaque
                                      .withValues(alpha: 0.025),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: CoresApp.destaque
                                        .withValues(alpha: 0.14),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 35,
                                            height: 35,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: CoresApp.destaque
                                                  .withValues(alpha: 0.10),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                9,
                                              ),
                                            ),
                                            child: Icon(
                                              Icons.access_time_filled_rounded,
                                              color: CoresApp.destaque,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Horas trabalhadas',
                                                  style: TextStyle(
                                                    color:
                                                        CoresApp.textoPrincipal,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Apontamentos cadastrados neste projeto',
                                                  style: TextStyle(
                                                    color: CoresApp
                                                        .textoSecundario,
                                                    fontSize: 9,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CoresApp.destaque
                                                  .withValues(alpha: 0.09),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                20,
                                              ),
                                            ),
                                            child: Text(
                                              '${logs.length} apontamento(s)',
                                              style: TextStyle(
                                                color: CoresApp.destaque,
                                                fontSize: 8,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        '${logs.length} apontamentos | $registeredCount registrados',
                                        style: TextStyle(
                                            color: CoresApp.textoSecundario,
                                            fontSize: 11),
                                      ),
                                      const SizedBox(height: 12),
                                      if (logs.isEmpty)
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 15,
                                            vertical: 22,
                                          ),
                                          decoration: BoxDecoration(
                                            color: CoresApp.textoPrincipal
                                                .withValues(alpha: 0.018),
                                            borderRadius:
                                                BorderRadius.circular(9),
                                            border: Border.all(
                                              color: CoresDashboard.tabelaBorda,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              Icon(
                                                Icons.schedule_outlined,
                                                color: CoresApp.textoSecundario,
                                                size: 26,
                                              ),
                                              SizedBox(height: 8),
                                              Text(
                                                'Nenhum horário encontrado',
                                                style: TextStyle(
                                                  color:
                                                      CoresApp.textoPrincipal,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else ...[
                                        Text(
                                          'Lançamentos de horas',
                                          style: TextStyle(
                                            color: CoresApp.textoPrincipal,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ...logs.map(
                                          (log) => _buildTimeLogCard(log),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),

                              // ==================================================
                              // ETAPAS
                              // ==================================================

                              if (subTasks.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.account_tree_rounded,
                                      color: CoresApp.destaque,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      'Etapas do projeto',
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: CoresApp.destaque
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${subTasks.length}',
                                        style: TextStyle(
                                          color: CoresApp.destaque,
                                          fontSize: 8,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                ...subTasks.map(
                                  (task) {
                                    final stage = _stringValue(
                                      task,
                                      'stage',
                                      '-',
                                    );

                                    final status = _stringValue(
                                      task,
                                      'status',
                                      'TRAB_FIM',
                                    );

                                    final taskStart = _parseDate(
                                      task['startDate'],
                                    );

                                    final taskEnd = _parseDate(
                                      task['planEnd'],
                                    );

                                    return Container(
                                      margin: const EdgeInsets.only(
                                        bottom: 7,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: CoresApp.textoPrincipal
                                            .withValues(alpha: 0.025),
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: CoresDashboard.tabelaBorda,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 30,
                                            height: 30,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: CoresApp.sucesso
                                                  .withValues(alpha: 0.08),
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                            ),
                                            child: Icon(
                                              Icons.check_rounded,
                                              color: CoresApp.sucesso,
                                              size: 17,
                                            ),
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  stage,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color:
                                                        CoresApp.textoPrincipal,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${_formatDate(taskStart)} - '
                                                  '${_formatDate(taskEnd)}',
                                                  style: TextStyle(
                                                    color: CoresApp
                                                        .textoSecundario,
                                                    fontSize: 9.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          _buildTaskStatusBadge(
                                            status,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],

                              // ==================================================
                              // RECURSOS
                              // ==================================================

                              if (excelLink.trim().isNotEmpty ||
                                  folderPath.trim().isNotEmpty) ...[
                                const SizedBox(height: 18),
                                if (ProjectArchiveDialog.acceptsFolder(
                                        folderPath) &&
                                    ProjectArchiveDialog.allowed)
                                  OutlinedButton.icon(
                                      icon: const Icon(
                                          Icons.drive_file_move_outline),
                                      label: const Text(
                                          'Mover pasta para Finalizados'),
                                      onPressed: () async {
                                        final result =
                                            await ProjectArchiveDialog.show(
                                                context,
                                                projectId: id,
                                                folder: folderPath,
                                                excel: excelLink);
                                        if (result != null && context.mounted) {
                                          Navigator.pop(context);
                                        }
                                      }),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.folder_open_rounded,
                                      color: CoresApp.destaque,
                                      size: 17,
                                    ),
                                    SizedBox(width: 7),
                                    Text(
                                      'Recursos',
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                LayoutBuilder(
                                  builder: (
                                    context,
                                    constraints,
                                  ) {
                                    AppAppearance.watch(context);

                                    if (constraints.maxWidth < 500) {
                                      return Column(
                                        children: [
                                          if (excelLink.trim().isNotEmpty)
                                            _buildResourceButton(
                                              icon: Icons.table_view_rounded,
                                              title: 'Arquivo Excel',
                                              subtitle: 'Abrir arquivo/link',
                                              onPressed: () =>
                                                  _openProjectResource(
                                                      excelLink, id,
                                                      field: 'excelLink'),
                                            ),
                                          if (excelLink.trim().isNotEmpty &&
                                              folderPath.trim().isNotEmpty)
                                            const SizedBox(height: 10),
                                          if (folderPath.trim().isNotEmpty)
                                            _buildResourceButton(
                                              icon: Icons.folder_rounded,
                                              title: 'Pasta do projeto',
                                              subtitle: 'Abrir pasta',
                                              onPressed: () =>
                                                  _openProjectResource(
                                                      folderPath, id,
                                                      field: 'folderPath'),
                                            ),
                                        ],
                                      );
                                    }

                                    return Row(
                                      children: [
                                        if (excelLink.trim().isNotEmpty)
                                          Expanded(
                                            child: _buildResourceButton(
                                              icon: Icons.table_view_rounded,
                                              title: 'Arquivo Excel',
                                              subtitle: 'Abrir arquivo/link',
                                              onPressed: () =>
                                                  _openProjectResource(
                                                      excelLink, id,
                                                      field: 'excelLink'),
                                            ),
                                          ),
                                        if (excelLink.trim().isNotEmpty &&
                                            folderPath.trim().isNotEmpty)
                                          const SizedBox(width: 10),
                                        if (folderPath.trim().isNotEmpty)
                                          Expanded(
                                            child: _buildResourceButton(
                                              icon: Icons.folder_rounded,
                                              title: 'Pasta do projeto',
                                              subtitle: 'Abrir pasta',
                                              onPressed: () =>
                                                  _openProjectResource(
                                                      folderPath, id,
                                                      field: 'folderPath'),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),

                    // ==================================================
                    // RODAPÉ
                    // ==================================================

                    Container(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        10,
                        20,
                        14,
                      ),
                      decoration: BoxDecoration(
                        color: CoresDashboard.tabelaCabecalho,
                        border: Border(
                          top: BorderSide(
                            color: CoresDashboard.tabelaBorda,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 15,
                            ),
                            label: const Text('Fechar'),
                            style: TextButton.styleFrom(
                              foregroundColor: CoresApp.destaque,
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
