import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../data/services/file_download.dart';
import 'package:gerenciador_horas/shared/widgets/redesign_components.dart';
import 'package:gerenciador_horas/core/theme/app_visuals.dart';
import 'package:gerenciador_horas/domain/models/work_duration.dart';
import 'completed_project_summary.dart';
import '../projects/dialogs/project_archive_dialog.dart';
import '../../data/services/project_file_service.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:gerenciador_horas/shared/widgets/cabecalho.dart';
import 'package:gerenciador_horas/core/theme/cores_app.dart';

// As partes compartilham a biblioteca privada e mantêm os callbacks da tela.
part 'parts/completed_project_data.dart';
part 'parts/completed_project_cells.dart';
part 'parts/completed_project_header.dart';
part 'parts/completed_project_filters.dart';
part 'parts/completed_project_export.dart';
part 'parts/completed_project_rows.dart';
part 'parts/completed_project_table.dart';
part 'parts/completed_project_time_logs.dart';
part 'parts/completed_project_resources.dart';
part 'parts/completed_project_details.dart';
part 'parts/completed_project_actions.dart';

/// Histórico de projetos finalizados, com consulta, exportação e ações confirmadas.
class CompletedProjectsScreen extends StatefulWidget {
  final FirebaseService firebaseService;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;

  /// Mantido para não quebrar chamadas existentes da navegação.
  final String userName;

  const CompletedProjectsScreen({
    super.key,
    required this.firebaseService,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.userName,
  });

  @override
  State<CompletedProjectsScreen> createState() =>
      _CompletedProjectsScreenState();
}

class _CompletedProjectsScreenState extends State<CompletedProjectsScreen> {
  void _updateCompletedState(VoidCallback update) => setState(update);

  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  final Set<String> _expandedProjectIds = {};

  String _searchQuery = '';
  String? _serviceFilter, _leaderFilter;
  DateTimeRange? _periodFilter;
  int _page = 0, _pageSize = 20;

  final TimeLogStore _timeLogStore = TimeLogStore();

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    _timeLogStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: Cabecalho(
        selectedIndex: widget.selectedIndex,
        onSelectTab: widget.onSelectTab,
        searchQuery: '',
        onSearchChanged: (_) {},
        userName: widget.userName,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                0,
                12,
                0,
                12,
              ),
              child: StreamBuilder(
                stream: widget.firebaseService.getCompletedProjectsStream(),
                builder: (context, snapshot) {
                  AppAppearance.watch(context);
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: _cardDecoration(
                          radius: 14,
                        ),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: CoresApp.destaque,
                          ),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: CoresDashboard.tabelaFundo,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: CoresApp.erro.withValues(alpha: 0.30),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: CoresApp.overlay.withValues(alpha: 0.18),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: CoresApp.erro.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.error_outline_rounded,
                                color: CoresApp.erro,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Erro ao carregar trabalhos finalizados',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${snapshot.error}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: CoresApp.textoSecundario,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final List<dynamic> rawProjects = snapshot.data is List
                      ? List<dynamic>.from(
                          snapshot.data as List,
                        )
                      : <dynamic>[];

                  final allProjects = _convertProjects(
                    rawProjects,
                  );

                  final completedProjects = _filterProjects(
                    allProjects,
                  );

                  int totalSubTasks = 0;

                  for (final project in completedProjects) {
                    totalSubTasks += _getSubTasks(project).length;
                  }

                  DateTime? latestFinalized;

                  for (final project in completedProjects) {
                    final date = _parseDate(
                      project['finalizedAt'],
                    );

                    if (date == null) {
                      continue;
                    }

                    if (latestFinalized == null ||
                        date.isAfter(latestFinalized)) {
                      latestFinalized = date;
                    }
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        child: _buildPageTitle(
                          allProjects: allProjects,
                          completedProjects: completedProjects,
                          totalSubTasks: totalSubTasks,
                          latestFinalized: latestFinalized,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildFilters(allProjects),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          child: _buildCompletedProjectsTable(
                            completedProjects,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
