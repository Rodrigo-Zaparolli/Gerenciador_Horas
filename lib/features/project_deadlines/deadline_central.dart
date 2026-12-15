import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';
import '../../core/theme/app_appearance.dart';
import '../../domain/models/project_model.dart';
import '../admin/account_access_controller.dart';
import 'deadline_data.dart';

/// Read-only, account-scoped deadline consultation. No Excel/E-Desk operations.
class DeadlineCentralButton extends StatelessWidget {
  const DeadlineCentralButton({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) =>
          !AccountAccessController.instance.allows('projects')
              ? const SizedBox.shrink()
              : OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10))),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: const Text('Central de Prazos'),
                  onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const DeadlineCentral())));
}

class DeadlineCentral extends StatefulWidget {
  const DeadlineCentral(
      {super.key, this.load, this.now, this.monthOnly = false});
  final Future<List<ProjectDeadline>> Function()? load;
  final DateTime? now;
  final bool monthOnly;
  @override
  State<DeadlineCentral> createState() => _DeadlineCentralState();
}

class _DeadlineCentralState extends State<DeadlineCentral> {
  final search = TextEditingController();
  final expanded = <String>{};
  List<ProjectDeadline> data = [];
  DeadlineState? status;
  String? leader;
  bool busy = true, maximized = false, flat = false;
  String period = 'all';
  String? error, uid;
  int generation = 0;
  DateTime get now => widget.now ?? DateTime.now();
  bool get authorized =>
      widget.load != null ||
      (uid != null &&
          FirebaseAuth.instance.currentUser?.uid == uid &&
          AccountAccessController.instance.allows('projects') &&
          (!data.any((d) => d.archived) ||
              AccountAccessController.instance.allows('completed')));
  @override
  void initState() {
    super.initState();
    if (widget.monthOnly) {
      period = 'month';
      flat = true;
    }
    uid = widget.load == null ? FirebaseAuth.instance.currentUser?.uid : null;
    AccountAccessController.instance.addListener(accessChanged);
    reload();
  }

  void accessChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    generation++;
    search.dispose();
    AccountAccessController.instance.removeListener(accessChanged);
    super.dispose();
  }

  Future<void> reload() async {
    final ticket = ++generation;
    setState(() {
      busy = true;
      error = null;
      data = [];
    });
    try {
      List<ProjectDeadline> result;
      if (widget.load != null) {
        result = await widget.load!();
      } else {
        if (!authorized) throw StateError('Acesso indisponível.');
        final projects = <String, ProjectModel>{}, archived = <String>{};
        for (final collection in ['projects', 'completed_projects']) {
          if (collection == 'completed_projects' &&
              !AccountAccessController.instance.allows('completed')) {
            continue;
          }
          QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
          do {
            Query<Map<String, dynamic>> query = FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection(collection)
                .orderBy(FieldPath.documentId)
                .limit(200);
            if (cursor != null) query = query.startAfterDocument(cursor);
            final page = await query
                .get(const GetOptions(source: Source.server))
                .timeout(const Duration(seconds: 30));
            if (!mounted || ticket != generation || !authorized) return;
            for (final doc in page.docs) {
              final raw = doc.data();
              final project =
                  ProjectModel.fromJson({...raw, 'id': raw['id'] ?? doc.id});
              if (projects.containsKey(project.id)) continue;
              projects[project.id] = project;
              if (collection == 'completed_projects') archived.add(project.id);
            }
            cursor = page.docs.length == 200 ? page.docs.last : null;
          } while (cursor != null);
        }
        result = projectDeadlines(projects.values.toList(), archived: archived);
      }
      if (mounted && ticket == generation && authorized) {
        setState(() => data = result);
      }
    } catch (_) {
      if (mounted && ticket == generation) {
        setState(() =>
            error = 'Não foi possível carregar os prazos. Tente novamente.');
      }
    } finally {
      if (mounted && ticket == generation) setState(() => busy = false);
    }
  }

  String date(DateTime? value) => value == null
      ? '—'
      : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
  String label(DeadlineState state) => switch (state) {
        DeadlineState.late => 'Em atraso',
        DeadlineState.today => 'Vencem hoje',
        DeadlineState.soon => 'Próximos 7 dias',
        DeadlineState.future => 'No prazo',
        DeadlineState.done => 'Concluídas',
        DeadlineState.none => 'Sem prazo definido'
      };
  Color color(DeadlineState state) => switch (state) {
        DeadlineState.late => AppPalette.danger,
        DeadlineState.today || DeadlineState.soon => AppPalette.warning,
        DeadlineState.done => AppPalette.success,
        DeadlineState.none => AppPalette.secondary,
        _ => AppPalette.accent
      };
  List<ProjectDeadline> get filtered {
    final q = search.text.trim().toLowerCase();
    final list = data.where((d) {
      if (status != null && d.state(now) != status) return false;
      if (leader != null && d.project.leader != leader) return false;
      if (q.isNotEmpty &&
          !'${d.project.id} ${d.project.client} ${d.stage}'
              .toLowerCase()
              .contains(q)) {
        return false;
      }
      if (period == 'week' &&
          (d.days(now) == null || d.days(now)! < 0 || d.days(now)! > 7)) {
        return false;
      }
      if (period == 'month' &&
          (d.end == null ||
              d.end!.year != now.year ||
              d.end!.month != now.month)) {
        return false;
      }
      return true;
    }).toList();
    list.sort(
        (a, b) => (a.end ?? DateTime(9999)).compareTo(b.end ?? DateTime(9999)));
    return list;
  }

  Widget badge(ProjectDeadline d) {
    final state = d.state(now), days = d.days(now);
    final text = state == DeadlineState.late
        ? '${-days!} dias em atraso'
        : state == DeadlineState.today
            ? 'Vence hoje'
            : state == DeadlineState.future || state == DeadlineState.soon
                ? 'Vence em $days dias'
                : label(state);
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
            color: color(state).withValues(alpha: .12),
            borderRadius: BorderRadius.circular(7)),
        child: Text(text,
            style: TextStyle(
                color: color(state),
                fontSize: 11,
                fontWeight: FontWeight.w700)));
  }

  Widget deadlineRow(ProjectDeadline d) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(builder: (context, c) {
        final name =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.stage.isEmpty ? 'Projeto sem etapas cadastradas' : d.stage,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${d.project.id} · ${d.project.client}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppPalette.secondary, fontSize: 11))
        ]);
        final dates = Text('${date(d.start)} → ${date(d.end)}',
            style: TextStyle(color: AppPalette.secondary, fontSize: 12));
        if (c.maxWidth < 650) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                const SizedBox(height: 7),
                dates,
                const SizedBox(height: 7),
                badge(d)
              ]);
        }
        return Row(children: [
          Expanded(flex: 3, child: name),
          Expanded(flex: 2, child: dates),
          SizedBox(width: 165, child: badge(d)),
          SizedBox(
              width: 130,
              child: Text(d.project.leader,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)))
        ]);
      }));
  Widget table(List<ProjectDeadline> rows) {
    if (rows.isEmpty) {
      return const Center(
          child: Text('Nenhum prazo encontrado para os filtros selecionados.'));
    }
    if (flat) {
      return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: AppPalette.border),
          itemBuilder: (_, i) => deadlineRow(rows[i]));
    }
    final groups = <String, List<ProjectDeadline>>{};
    for (final row in rows) {
      groups.putIfAbsent(row.project.id, () => []).add(row);
    }
    final projects = groups.values.toList();
    return ListView.builder(
        itemCount: projects.length,
        itemBuilder: (context, index) {
          final group = projects[index], project = group.first.project;
          final next =
              group.firstWhere((d) => !d.completed, orElse: () => group.first);
          return Column(children: [
            Material(
                color: AppPalette.accent.withValues(alpha: .045),
                child: InkWell(
                    onTap: () => setState(() => expanded.contains(project.id)
                        ? expanded.remove(project.id)
                        : expanded.add(project.id)),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        child: Row(children: [
                          Icon(
                              expanded.contains(project.id)
                                  ? Icons.expand_more
                                  : Icons.chevron_right,
                              color: AppPalette.accent),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(project.client,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(
                                    '${project.id} · ${group.length} etapas neste filtro',
                                    style: TextStyle(
                                        color: AppPalette.secondary,
                                        fontSize: 11))
                              ])),
                          const SizedBox(width: 10),
                          badge(next)
                        ])))),
            if (expanded.contains(project.id))
              for (final row in group) deadlineRow(row),
            Divider(height: 1, color: AppPalette.border)
          ]);
        });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AppAppearance.instance,
      builder: (context, _) {
        final rows = filtered,
            size = MediaQuery.sizeOf(context),
            width = size.width * (maximized ? .99 : .94);
        final leaders = data.map((d) => d.project.leader).toSet().toList()
          ..sort();
        return Dialog(
            insetPadding: const EdgeInsets.all(8),
            backgroundColor: Colors.transparent,
            child: Container(
                width: width,
                height: size.height * (maximized ? .98 : .9),
                decoration: AppVisuals.panel(waves: true, radius: 20),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                      child: Row(children: [
                        Icon(Icons.event_outlined,
                            color: AppPalette.accent, size: 30),
                        const SizedBox(width: 12),
                        const Expanded(
                            child: Text('Central de Prazos dos Projetos',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16))),
                        IconButton(
                            tooltip: 'Atualizar prazos',
                            onPressed: busy ? null : reload,
                            icon: const Icon(Icons.refresh)),
                        IconButton(
                            tooltip:
                                maximized ? 'Restaurar tamanho' : 'Maximizar',
                            onPressed: () =>
                                setState(() => maximized = !maximized),
                            icon: const Icon(Icons.fullscreen)),
                        IconButton(
                            tooltip: 'Fechar',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close))
                      ])),
                  Expanded(
                      child: !authorized
                          ? const Center(
                              child: Text(
                                  'O acesso mudou. Feche e reabra a Central.'))
                          : busy
                              ? const Center(child: CircularProgressIndicator())
                              : error != null
                                  ? Center(
                                      child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                          Text(error!),
                                          TextButton(
                                              onPressed: reload,
                                              child: const Text(
                                                  'Tentar novamente'))
                                        ]))
                                  : Column(children: [
                                      SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 16),
                                              child: Row(children: [
                                                for (final s in [
                                                  null,
                                                  ...DeadlineState.values
                                                ])
                                                  Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              right: 8),
                                                      child: ActionChip(
                                                          backgroundColor:
                                                              status == s
                                                                  ? AppPalette
                                                                      .accent
                                                                      .withValues(
                                                                          alpha:
                                                                              .16)
                                                                  : null,
                                                          label: Text(s == null
                                                              ? '${data.map((d) => d.project.id).toSet().length} Projetos'
                                                              : '${data.where((d) => d.state(now) == s).length} ${label(s)}'),
                                                          onPressed: () =>
                                                              setState(() =>
                                                                  status = s)))
                                              ]))),
                                      Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Wrap(
                                              spacing: 10,
                                              runSpacing: 8,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                SizedBox(
                                                    width: 260,
                                                    child: TextField(
                                                        controller: search,
                                                        onChanged: (_) =>
                                                            setState(() {}),
                                                        decoration: const InputDecoration(
                                                            isDense: true,
                                                            prefixIcon: Icon(
                                                                Icons.search),
                                                            hintText:
                                                                'ID, cliente ou etapa…',
                                                            border:
                                                                OutlineInputBorder()))),
                                                DropdownButton<String>(
                                                    value: leader,
                                                    hint: const Text(
                                                        'Todos os líderes'),
                                                    items: [
                                                      const DropdownMenuItem<
                                                              String>(
                                                          value: null,
                                                          child: Text(
                                                              'Todos os líderes')),
                                                      for (final l in leaders)
                                                        DropdownMenuItem(
                                                            value: l,
                                                            child: SizedBox(
                                                                width: 135,
                                                                child: Text(l,
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis)))
                                                    ],
                                                    onChanged: (v) => setState(
                                                        () => leader = v)),
                                                DropdownButton<String>(
                                                    value: period,
                                                    items: const [
                                                      DropdownMenuItem(
                                                          value: 'all',
                                                          child: Text(
                                                              'Todo o período')),
                                                      DropdownMenuItem(
                                                          value: 'week',
                                                          child: Text(
                                                              'Próximos 7 dias')),
                                                      DropdownMenuItem(
                                                          value: 'month',
                                                          child:
                                                              Text('Este mês'))
                                                    ],
                                                    onChanged: (v) => setState(
                                                        () => period = v!)),
                                                TextButton.icon(
                                                    onPressed: () =>
                                                        setState(() {
                                                          search.clear();
                                                          leader = null;
                                                          status = null;
                                                          period = 'all';
                                                        }),
                                                    icon: const Icon(
                                                        Icons.clear_all),
                                                    label:
                                                        const Text('Limpar')),
                                                FilterChip(
                                                    label: const Text(
                                                        'Todas as etapas'),
                                                    selected: flat,
                                                    onSelected: (v) => setState(
                                                        () => flat = v)),
                                              ])),
                                      Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16),
                                          child: Text(
                                              'Datas cadastradas no sistema · ${date(now)} · ${rows.length} etapas. Sem vencimento cadastrado: sem prazo definido.',
                                              style: TextStyle(
                                                  color: AppPalette.secondary,
                                                  fontSize: 11))),
                                      const SizedBox(height: 10),
                                      Expanded(
                                          child: Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 14),
                                              decoration:
                                                  AppVisuals.panel(radius: 12),
                                              clipBehavior: Clip.antiAlias,
                                              child: table(rows))),
                                    ])),
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        const Expanded(
                            child: Text(
                                'Somente consulta. Não altera datas nem executa ações no E-Desk.',
                                style: TextStyle(fontSize: 11))),
                        FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Fechar'))
                      ]))
                ])));
      });
}
