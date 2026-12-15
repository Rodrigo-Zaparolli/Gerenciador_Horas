part of '../tabela_projetos_widget.dart';

/// Private draft per editor opening; commits through the existing link service.
class _ProjectWorkEditorSession {
  _ProjectWorkEditorSession(this.table, this.project);
  final _TabelaProjetosWidgetState table;
  ProjectModel project;
  BuildContext get context => table.context;
  TabelaProjetosWidget get widget => table.widget;
  bool get mounted => table.mounted;
  List<String> get _tiposHsOpcoes => table._tiposHsOpcoes;
  String Function(List<TextEditingController>)
      get _calculateTotalEstimatedHours => table._calculateTotalEstimatedHours;
  InputDecoration Function(
          {required String label, IconData? icon, Widget? suffix})
      get _dialogInputDecoration => table._dialogInputDecoration;
  String Function(DateTime) get _formatDate => table._formatDate;
  void _updateTableState(VoidCallback update) =>
      table._updateTableState(update);
  late final ProjectLinkEdit linkEdit;
  late final TextEditingController idController;
  late final TextEditingController clientController;
  late final TextEditingController folderController;
  late final TextEditingController excelController;
  late final TextEditingController edeskLinkController;
  late final TextEditingController leaderController;
  late final TextEditingController serviceTypeController;
  late final TextEditingController hourTypeController;
  late final TextEditingController observacaoController;
  late final ScrollController linksScrollController;
  late bool atualizandoFasesEdesk;
  late bool savingLinks;
  late final Set<int> fasesSelecionadasEdesk;
  late List<TaskModel> tempSubTasks;
  late final TextEditingController estimatedHoursController;
  late final List<TextEditingController> subHoursControllers;
  late String selectedStatus;

  void open() {
    linkEdit = ProjectLinkEdit(project);
    project = linkEdit.draft;
    idController = TextEditingController(text: project.id);
    clientController = TextEditingController(text: project.client);
    folderController = TextEditingController(text: project.folderPath ?? '');
    excelController = TextEditingController(text: project.excelLink ?? '');
    edeskLinkController = TextEditingController(text: project.edeskRequestUrl ?? '');
    leaderController = TextEditingController(text: project.leader);
    serviceTypeController = TextEditingController(text: project.serviceType);
    hourTypeController = TextEditingController(text: project.hourType);
    observacaoController =
        TextEditingController(text: project.observacao ?? '');
    linksScrollController = ScrollController();
    atualizandoFasesEdesk = false;
    savingLinks = false;
    fasesSelecionadasEdesk = {};
    tempSubTasks = project.subTasks != null
        ? project.subTasks!
            .map((s) => TaskModel(
                subId: s.subId,
                stage: s.stage,
                status: s.status,
                startDate: s.startDate,
                planStart: s.planStart,
                planEnd: s.planEnd,
                estimatedHours: s.estimatedHours,
                hourType: _tiposHsOpcoes.contains(s.hourType)
                    ? s.hourType
                    : _tiposHsOpcoes.first,
                edeskUrl: s.edeskUrl,
                edeskSolicitacao: s.edeskSolicitacao,
                edeskPhaseName: s.edeskPhaseName,
                edeskIdTrabalho: s.edeskIdTrabalho))
            .toList()
        : [];
    estimatedHoursController = TextEditingController();
    subHoursControllers = [];
    for (final s in tempSubTasks) {
      final ctrl = TextEditingController(
        text: s.estimatedHours,
      );

      ctrl.addListener(() {
        estimatedHoursController.text = _calculateTotalEstimatedHours(
          subHoursControllers,
        );
      });

      subHoursControllers.add(ctrl);
    }
    estimatedHoursController.text = project.estimatedHours.isNotEmpty
        ? project.estimatedHours
        : _calculateTotalEstimatedHours(
            subHoursControllers,
          );
    selectedStatus = widget.statusList.contains(project.status)
        ? project.status
        : widget.statusList.isNotEmpty
            ? widget.statusList.first
            : '';
    _showEditor();
  }
}
