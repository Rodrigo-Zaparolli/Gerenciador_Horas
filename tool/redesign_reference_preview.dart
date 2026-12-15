// Local visual preview only. Never used by the production entry point.
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import '../test/support/redesign_firebase.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_background.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'package:gerenciador_horas/data/services/user_cache.dart';
import 'package:gerenciador_horas/features/work_formats/work_formats_screen.dart';
import 'package:gerenciador_horas/features/checklist_formats/checklist_formats_screen.dart';
import 'package:gerenciador_horas/features/orientations/orientacao_screen.dart';
import 'package:gerenciador_horas/features/completed_projects/completed_projects_screen.dart';
import 'package:gerenciador_horas/features/solicitacoes/solicitacoes_screen.dart';
import 'package:gerenciador_horas/features/tasks/tarefas_executadas_screen.dart';
import 'package:gerenciador_horas/features/metrics/metrics_screen.dart';
import 'package:gerenciador_horas/features/dashboard/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FirebasePlatform.instance = VisualCore();
  FirebaseAuthPlatform.instance = VisualAuth();
  FirebaseFirestorePlatform.instance = VisualFirestore()
    ..seed()
    ..seedGallery();
  await Firebase.initializeApp();
  LocalUserState.memory = {};
  UserCache()
    ..carregado = true
    ..userName = 'Consultor de teste';
  final preference = Uri.base.queryParameters['theme'];
  AppAppearance.instance.value = AppVisualTheme.values.firstWhere(
      (theme) => theme.preference == preference,
      orElse: () => AppVisualTheme.ocean);
  runApp(const Preview());
}

class Preview extends StatefulWidget {
  const Preview({super.key});
  @override
  State<Preview> createState() => PreviewState();
}

class PreviewState extends State<Preview> {
  int selected = int.tryParse(Uri.base.queryParameters['tab'] ?? '0') ?? 0;
  final store = TimeLogStore();
  @override
  void initState() {
    super.initState();
    store.startListeningToProjects(['900001']);
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  void select(int value) => setState(() => selected = value);
  @override
  Widget build(BuildContext context) {
    Widget page = switch (selected) {
      1 => WorkFormatsScreen(
          selectedIndex: 1, onSelectTab: select, userName: 'Teste'),
      6 => ChecklistFormatsScreen(
          selectedIndex: 6,
          onSelectTab: select,
          userName: 'Teste',
          timeLogStore: store),
      4 => OrientacaoScreen(
          selectedIndex: 4, onSelectTab: select, userName: 'Teste'),
      3 => CompletedProjectsScreen(
          firebaseService: FirebaseService(),
          selectedIndex: 3,
          onSelectTab: select,
          userName: 'Teste'),
      7 => SolicitacoesScreen(
          selectedIndex: 7, onSelectTab: select, userName: 'Teste'),
      5 => TarefasScreen(
          selectedIndex: 5,
          onSelectTab: select,
          userName: 'Teste',
          timeLogStore: store),
      2 => MetricsScreen(
          selectedIndex: 2,
          onSelectTab: select,
          userName: 'Teste',
          timeLogStore: store),
      _ => DashboardScreen(
          selectedIndex: 0,
          onSelectTab: select,
          workFormats: const [],
          timeLogStore: store),
    };
    return ValueListenableBuilder<AppVisualTheme>(
        valueListenable: AppAppearance.instance,
        builder: (_, theme, __) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme:
                theme.mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
            home: AppBackground(child: page)));
  }
}
