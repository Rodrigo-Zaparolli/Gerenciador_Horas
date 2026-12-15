import '../../core/theme/app_visuals.dart';
import 'app_version_badge.dart';
import '../../features/admin/account_access_controller.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/admin/ratings/rating_dialog.dart';
import '../../features/admin/feedback/feedback_panel.dart';
import '../../features/admin/account_policy.dart';
import '../../features/admin/monitoring/usage_privacy_dialog.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'dart:convert';
import '../../features/assistant/beta_access.dart';
import '../../features/assistant/beta_controls.dart';
import 'adaptive_header_navigation.dart';
import 'header_edesk_credentials_dialog.dart';
import 'header_navigation.dart';
import 'user_account_menu.dart';
import '../../data/services/archive_destination_store.dart';
import 'package:flutter/foundation.dart';
import 'package:gerenciador_horas/data/services/edesk_integration.dart';
import 'package:gerenciador_horas/features/backup/backup_dialog.dart';
import 'package:gerenciador_horas/features/edesk/edesk_history_dialog.dart';
import 'package:gerenciador_horas/features/projects/dialogs/archive_destination_dialog.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:gerenciador_horas/core/theme/cores_app.dart';
import 'package:gerenciador_horas/data/services/user_cache.dart';
import 'package:gerenciador_horas/data/services/edesk_credentials_service.dart';

class Cabecalho extends StatefulWidget implements PreferredSizeWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final String userName;

  const Cabecalho({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.userName,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  State<Cabecalho> createState() => _CabecalhoState();
}

class _CabecalhoState extends State<Cabecalho> {
  final UserCache _cache = UserCache();

  final EdeskCredentialsService _edeskCredentials = EdeskCredentialsService();

  late final TextEditingController _searchController;

  bool _carregandoFoto = false;

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController(
      text: widget.searchQuery,
    );

    if (!_cache.carregado) {
      _carregarFotoDoFirestore();
    }
  }

  @override
  void didUpdateWidget(covariant Cabecalho oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.searchQuery != widget.searchQuery &&
        _searchController.text != widget.searchQuery) {
      _searchController.text = widget.searchQuery;

      _searchController.selection = TextSelection.collapsed(
        offset: _searchController.text.length,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // FOTO / USUÁRIO
  // ============================================================

  Future<void> _carregarFotoDoFirestore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _cache.carregado = true;
        return;
      }

      _cache.userName = user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : user.email?.split('@').first ?? widget.userName;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null) {
        final fotoBase64 = data['photoBase64'];

        if (fotoBase64 is String && fotoBase64.isNotEmpty) {
          try {
            final bytes = base64Decode(fotoBase64);

            _cache.fotoPerfilProvider = MemoryImage(bytes);
          } catch (_) {
            _cache.fotoPerfilProvider = null;
          }
        }
      }

      _cache.carregado = true;

      if (mounted && context.mounted) {
        setState(() {});
      }
    } catch (_) {
      _cache.carregado = true;
    }
  }

  Future<void> _alterarFotoPerfil() async {
    if (_carregandoFoto) return;

    try {
      final picker = ImagePicker();

      final XFile? imagem = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 70,
      );

      if (imagem == null) return;

      setState(() {
        _carregandoFoto = true;
      });

      final bytes = await imagem.readAsBytes();
      final base64Imagem = base64Encode(bytes);

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {
          'photoBase64': base64Imagem,
        },
        SetOptions(merge: true),
      );

      _cache.fotoPerfilProvider = MemoryImage(bytes);
      _cache.carregado = true;

      if (mounted && context.mounted) {
        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto de perfil atualizada.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível alterar a foto: $e',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted && context.mounted) {
        setState(() {
          _carregandoFoto = false;
        });
      }
    }
  }

  String _getUserName() {
    final cacheName = _cache.userName.trim();

    if (cacheName.isNotEmpty) {
      return cacheName;
    }

    final user = FirebaseAuth.instance.currentUser;

    final displayName = user?.displayName?.trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    final email = user?.email?.trim();

    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    final widgetName = widget.userName.trim();

    if (widgetName.isNotEmpty) {
      return widgetName;
    }

    return 'Usuário';
  }

  // ============================================================
  // CREDENCIAIS E-DESK
  // ============================================================

  Future<void> _abrirCredenciaisEdesk() => HeaderEdeskCredentialsDialog(
        context: context,
        credentials: _edeskCredentials,
        isOriginMounted: () => mounted,
      ).show();

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _confirmarLogout() async {
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) {
        AppAppearance.watch(context);
        return AlertDialog(
          backgroundColor: CoresApp.superficie,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Sair da conta',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Deseja realmente sair da sua conta?',
            style: TextStyle(
              color: CoresApp.textoSecundario,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.primaria,
                foregroundColor: AppPalette.foregroundOn(CoresApp.primaria),
              ),
              child: const Text('Sair'),
            ),
          ],
        );
      },
    );

    if (resultado == true) {
      await _realizarLogout();
    }
  }

  Future<void> _realizarLogout() async {
    try {
      await FirebaseAuth.instance.signOut();

      _cache.carregado = false;
      _cache.userName = '';
      _cache.fotoPerfilProvider = null;
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erro ao sair da conta: $e',
            ),
          ),
        );
      }
    }
  }

  // ============================================================
  // MENU DO USUÁRIO
  // ============================================================

  Future<void> _abrirSugestoes() async {
    if (!adminAccessEnabled || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Sugestões e melhorias')),
        body:
            const Padding(padding: EdgeInsets.all(16), child: FeedbackPanel()),
      ),
    ));
  }

  Future<void> _abrirMenuUsuario() async {
    final credentials = _edeskCredentials.possuiCredenciais();
    final user = FirebaseAuth.instance.currentUser;
    final destination = user == null
        ? Future<String?>.value(null)
        : FirebaseArchiveDestinationStore().load(user.uid).then((value) =>
            FirebaseAuth.instance.currentUser?.uid == user.uid
                ? value?.path
                : null);
    final escolha = await showDialog<String>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => Padding(
        padding: const EdgeInsets.only(top: 68),
        child: SizedBox.expand(
            child: UserAccountMenu(
          name: _getUserName(),
          email: user?.email ?? '',
          avatar: _buildProfileAvatar(size: 64),
          administrator: AccountAccessController.instance.administrator,
          feedbackEnabled: adminAccessEnabled,
          webIntegration: kIsWeb,
          credentials: credentials,
          archiveDestination: destination,
        )),
      ),
    );

    if (!mounted || !context.mounted) return;

    if (escolha == 'admin') {
      if (AccountAccessController.instance.administrator) {
        final tab = await Navigator.of(context).push<int>(
            MaterialPageRoute<int>(builder: (_) => const AdminScreen()));
        if (mounted && tab != null) widget.onSelectTab(tab);
      }
    } else if (escolha == 'feedback' && adminAccessEnabled) {
      await _abrirSugestoes();
    } else if (escolha == 'rating' && adminAccessEnabled) {
      await showDialog<void>(
          context: context, builder: (_) => const RatingDialog());
    } else if (escolha == 'usage-privacy') {
      await showUsagePrivacy(context);
    } else if (escolha == 'archive-destination') {
      final saved = await ArchiveDestinationDialog.show(context);
      if (saved == true && mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Destino dos projetos finalizados salvo para sua conta.')));
      }
    } else if (escolha == 'backup') {
      await showBackupDialog(context);
    } else if (escolha == 'history') {
      await showEdeskHistory(context);
    } else if (escolha == 'integration') {
      await showIntegrationStatus(context);
    } else if (escolha == 'edesk') {
      await _abrirCredenciaisEdesk();
    } else if (escolha == 'foto') {
      await _alterarFotoPerfil();
    } else if (escolha == 'logout') {
      await _confirmarLogout();
    }
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _buildProfileAvatar({
    double size = 38,
  }) {
    final foto = _cache.fotoPerfilProvider;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: CoresApp.borda,
          width: 1.5,
        ),
      ),
      child: ClipOval(
        child: foto != null
            ? Image(
                image: foto,
                fit: BoxFit.cover,
              )
            : Container(
                color: CoresApp.primaria.withValues(alpha: 0.18),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: CoresApp.primaria,
                  size: size * 0.52,
                ),
              ),
      ),
    );
  }

  // ============================================================
  // NAVEGAÇÃO
  // ============================================================

  Future<void> _abrirMenuNavegacao() async {
    final escolha = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          HeaderNavigationSheet(selectedIndex: widget.selectedIndex),
    );
    if (!mounted || escolha == null) return;
    widget.onSelectTab(escolha);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final width = MediaQuery.of(context).size.width;

    final bool isVeryCompact = width < 850;
    final bool isCompact = width < 1500;

    // ============================================================
    // DIMENSÕES RESPONSIVAS
    // ============================================================

    final double logoWidth = isVeryCompact
        ? (width < 400 ? 80 : 96)
        : isCompact
            ? 156
            : 190;

    final double searchWidth = isCompact ? 140 : 185;

    final bool mostrarNomeUsuario = width >= 980;

    final double nomeUsuarioWidth = width >= 1200 ? 145 : 82;

    final userName = _getUserName();

    return Material(
      color: AppPalette.prism?.header ?? AppPalette.surface,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: AppPalette.prism != null
                  ? [AppPalette.header, AppPalette.header]
                  : [AppPalette.field, AppPalette.surface]),
          border: Border(
            bottom: BorderSide(
              color: AppVisuals.edge,
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              // ==================================================
              // LOGO
              // ==================================================

              Padding(
                padding: EdgeInsets.only(
                  left: isVeryCompact ? 8 : 12,
                  right: isVeryCompact ? 6 : 10,
                ),
                child: SizedBox(
                  width: logoWidth,
                  height: 44,
                  child: Semantics(
                    label: 'Gerenciador de Horas',
                    child: Row(
                      children: [
                        Icon(Icons.access_time_rounded,
                            size: isVeryCompact ? 26 : 30,
                            color: AppPalette.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isVeryCompact
                                          ? 'GH'
                                          : 'Gerenciador\nde Horas',
                                      maxLines: 2,
                                      style: TextStyle(
                                        color: AppPalette.text,
                                        fontSize: isCompact ? 13 : 16,
                                        height: 1.15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (isCompact) const AppVersionBadge(),
                                  ])),
                        ),
                        if (!isCompact) ...[
                          const SizedBox(width: 4),
                          const AppVersionBadge(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              Container(
                width: 1,
                height: 30,
                color: CoresApp.bordaSuave,
              ),

              const SizedBox(width: 4),

              // ==================================================
              // NAVEGAÇÃO
              // ==================================================

              if (isVeryCompact)
                IconButton(
                  tooltip: 'Navegação',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(
                    minWidth: 42,
                    minHeight: 42,
                  ),
                  onPressed: _abrirMenuNavegacao,
                  icon: Icon(
                    Icons.menu_rounded,
                    color: CoresApp.textoPrincipal,
                  ),
                )
              else
                Expanded(
                  child: AdaptiveHeaderNavigation(
                    labels: headerNavigationItems
                        .map((item) => item.label)
                        .toList(),
                    itemBuilder: (index) => HeaderNavigationTab(
                      item: headerNavigationItems[index],
                      selectedIndex: widget.selectedIndex,
                      onSelectTab: widget.onSelectTab,
                    ),
                  ),
                ),

              if (!isVeryCompact) const SizedBox(width: 6),
              if (Firebase.apps.isNotEmpty &&
                  BetaAccess.allows(
                      uid: FirebaseAuth.instance.currentUser?.uid,
                      email: FirebaseAuth.instance.currentUser?.email))
                const BetaHeaderControl(),

              // ==================================================
              // BUSCA
              // ==================================================

              if (!isVeryCompact && widget.selectedIndex == 5)
                Flexible(
                  flex: 0,
                  child: SizedBox(
                    width: searchWidth,
                    height: 38,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        widget.onSearchChanged(value);
                        setState(() {});
                      },
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                        fontSize: 12.5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Pesquisar...',
                        hintStyle: TextStyle(
                          color: CoresApp.textoFraco,
                          fontSize: 12,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: CoresApp.textoSecundario,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Limpar',
                                padding: EdgeInsets.zero,
                                onPressed: () {
                                  _searchController.clear();
                                  widget.onSearchChanged('');
                                  setState(() {});
                                },
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 17,
                                  color: CoresApp.textoSecundario,
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: CoresApp.superficieEscura,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: BorderSide(
                            color: CoresApp.bordaSuave,
                          ),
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
                            color: CoresApp.primaria,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              const SizedBox(width: 6),

              Container(
                width: 1,
                height: 30,
                color: CoresApp.bordaSuave,
              ),

              // ==================================================
              // PERFIL
              // ==================================================

              const SizedBox(width: 6),

              if (adminAccessEnabled)
                Tooltip(
                  message: 'Sugestões e melhorias',
                  child: isCompact || isVeryCompact
                      ? IconButton(
                          tooltip: 'Sugestões e melhorias',
                          onPressed: _abrirSugestoes,
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                        )
                      : TextButton.icon(
                          onPressed: _abrirSugestoes,
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 19),
                          label: const Text('Sugestões'),
                        ),
                ),
              const ThemeToggleButton(),

              if (kIsWeb) const EdeskConnectionButton(),

              if (isVeryCompact)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _abrirMenuUsuario,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Stack(
                      children: [
                        _buildProfileAvatar(size: 38),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: CoresApp.sucesso,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: CoresApp.fundo,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _abrirMenuUsuario,
                  child: Container(
                    height: 42,
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 5 : 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: CoresApp.superficie,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CoresApp.bordaSuave,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          children: [
                            _buildProfileAvatar(
                              size: isCompact ? 34 : 36,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: CoresApp.sucesso,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: CoresApp.fundo,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (mostrarNomeUsuario) ...[
                          SizedBox(
                            width: width >= 1200 ? 9 : 6,
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: nomeUsuarioWidth,
                              minWidth: 0,
                            ),
                            child: Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                        ],
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: CoresApp.textoSecundario,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }
}
