import 'package:flutter/material.dart';
import '../../core/theme/app_appearance.dart';
import '../../core/theme/app_background.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';

/// Account workspace; action identifiers and authorization stay in the header.
class UserAccountMenu extends StatelessWidget {
  const UserAccountMenu(
      {super.key,
      required this.name,
      required this.avatar,
      required this.administrator,
      required this.feedbackEnabled,
      required this.webIntegration,
      required this.credentials,
      this.email = '',
      this.archiveDestination});

  final String name, email;
  final Widget avatar;
  final bool administrator, feedbackEnabled, webIntegration;
  final Future<bool> credentials;
  final Future<String?>? archiveDestination;

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    void open(String action) => Navigator.of(context).pop(action);
    final entries = <({String id, String title, IconData icon, Color color})>[
      if (administrator)
        (
          id: 'admin',
          title: 'Gerenciar usuários',
          icon: Icons.people_outline_rounded,
          color: Colors.lightBlue
        ),
      if (feedbackEnabled) ...[
        (
          id: 'rating',
          title: 'Avaliar o sistema',
          icon: Icons.star_rounded,
          color: AppPalette.warning
        ),
        (
          id: 'feedback',
          title: 'Sugestões e melhorias',
          icon: Icons.chat_bubble_outline_rounded,
          color: AppVisuals.violet
        ),
        (
          id: 'usage-privacy',
          title: 'Privacidade e uso',
          icon: Icons.shield_outlined,
          color: Colors.lightBlue
        ),
      ],
      if (webIntegration)
        (
          id: 'integration',
          title: 'Estado da integração E-Desk',
          icon: Icons.link_rounded,
          color: AppPalette.accent
        ),
      (
        id: 'backup',
        title: 'Backup e restauração',
        icon: Icons.backup_outlined,
        color: AppPalette.success
      ),
    ];
    Widget icon(IconData data, Color color, {double size = 44}) => Container(
        width: size,
        height: size,
        decoration: AppVisuals.iconTile(accent: color),
        child: Icon(data, color: color, size: size * .48));
    Widget panel(Widget child, {Color? color, bool waves = false}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: AppVisuals.panel(accent: color, waves: waves),
        child: child);
    Widget heading(IconData data, String title, String subtitle,
            {Color? color}) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          icon(data, color ?? AppPalette.accent),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: TextStyle(
                        color: AppPalette.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style:
                        TextStyle(color: AppPalette.secondary, fontSize: 12)),
              ])),
        ]);
    Widget navigation(String id, IconData data, String label,
            {bool selected = false}) =>
        Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Material(
                color: Colors.transparent,
                child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: id == 'account' ? null : () => open(id),
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        decoration: selected
                            ? AppVisuals.panel(prominent: true, radius: 10)
                            : null,
                        child: Row(children: [
                          Icon(data,
                              color: selected
                                  ? AppPalette.accent
                                  : AppPalette.secondary,
                              size: 21),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(label,
                                  style: TextStyle(
                                      color: AppPalette.text,
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500))),
                        ])))));

    Widget profile() => panel(
        Row(children: [
          Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.accent, width: 2)),
              child: avatar),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(name,
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.text)),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                              color: AppPalette.success.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(20)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: AppPalette.success),
                            const SizedBox(width: 5),
                            Flexible(
                                child: Text('Conta conectada',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppPalette.success)))
                          ])),
                    ]),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(email,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(color: AppPalette.secondary, fontSize: 12))
                ],
              ])),
          const SizedBox(width: 8),
          IconButton(
              tooltip: 'Alterar foto de perfil',
              onPressed: () => open('foto'),
              icon: Icon(Icons.edit_outlined, color: AppPalette.accent)),
        ]),
        waves: true);

    Widget shortcuts() =>
        panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(Icons.bolt_rounded, 'Acesso rápido',
              'Principais ações e configurações do sistema'),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (_, box) {
            final columns = box.maxWidth >= 900
                ? 6
                : box.maxWidth >= 650
                    ? 3
                    : 2;
            final width = (box.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: entries
                    .map((entry) => SizedBox(
                        width: width,
                        height: 112,
                        child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                                onTap: () => open(entry.id),
                                borderRadius: BorderRadius.circular(12),
                                child: Ink(
                                    decoration: AppVisuals.panel(
                                        accent: entry.color, radius: 12),
                                    child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(entry.icon,
                                                  size: 30, color: entry.color),
                                              const SizedBox(height: 10),
                                              Text(entry.title,
                                                  maxLines: 2,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                      color: AppPalette.text,
                                                      fontSize: 12,
                                                      height: 1.25,
                                                      fontWeight:
                                                          FontWeight.w600)),
                                            ])))))))
                    .toList());
          }),
        ]));

    Widget archive() =>
        panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(Icons.folder_open_rounded, 'Pasta de projetos finalizados',
              'Defina o destino padrão para os projetos concluídos.'),
          const SizedBox(height: 16),
          FutureBuilder<String?>(
              future: archiveDestination,
              builder: (_, snapshot) => OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 16)),
                    onPressed: () => open('archive-destination'),
                    icon: const Icon(Icons.folder_outlined, size: 20),
                    label: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                            snapshot.connectionState == ConnectionState.waiting
                                ? 'Consultando destino…'
                                : snapshot.hasError
                                    ? 'Conferir destino dos projetos'
                                    : snapshot.data ??
                                        'Definir pasta de destino',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12))),
                  )),
        ]));
    Widget history() =>
        panel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(Icons.history_rounded, 'Histórico de envios ao E-Desk',
              'Consulte o resultado dos envios realizados.',
              color: Colors.lightBlue),
          const SizedBox(height: 16),
          Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                  onPressed: () => open('history'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Ver histórico'))),
        ]));
    Widget access() => panel(LayoutBuilder(builder: (_, box) {
          final title = heading(
              Icons.lock_outline_rounded,
              'Credenciais E-Desk',
              'Configure o acesso automático à sua conta.',
              color: AppVisuals.violet);
          final controls = Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FutureBuilder<bool>(
                    future: credentials,
                    builder: (_, snapshot) => Text(
                        snapshot.connectionState == ConnectionState.waiting
                            ? 'Verificando…'
                            : snapshot.hasError
                                ? 'Conferir configuração'
                                : snapshot.data == true
                                    ? '● Configurado'
                                    : 'Não configurado',
                        style: TextStyle(
                            fontSize: 12,
                            color: snapshot.data == true
                                ? AppPalette.success
                                : AppPalette.secondary))),
                OutlinedButton.icon(
                    onPressed: () => open('edesk'),
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: const Text('Configurar')),
              ]);
          return box.maxWidth >= 720
              ? Row(children: [
                  Expanded(child: title),
                  const SizedBox(width: 14),
                  controls
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const SizedBox(height: 14), controls]);
        }), color: AppVisuals.violet);

    return Material(
        color: AppPalette.background,
        child: AppBackground(child: LayoutBuilder(builder: (_, constraints) {
          final wide = constraints.maxWidth >= 850;
          final content = SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                profile(),
                const SizedBox(height: 16),
                shortcuts(),
                const SizedBox(height: 16),
                LayoutBuilder(
                    builder: (_, box) => box.maxWidth >= 720
                        ? IntrinsicHeight(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                Expanded(child: archive()),
                                const SizedBox(width: 16),
                                Expanded(child: history())
                              ]))
                        : Column(children: [
                            archive(),
                            const SizedBox(height: 16),
                            history()
                          ])),
                const SizedBox(height: 16),
                access(),
              ]));
          final sidebar =
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 0, 18),
                child: heading(Icons.settings_outlined, 'Configurações',
                    'Sua conta e preferências')),
            Expanded(
                child: SingleChildScrollView(
                    child: panel(
                        Column(children: [
                          navigation('account', Icons.person_outline_rounded,
                              'Minha conta',
                              selected: true),
                          for (final entry in entries)
                            navigation(entry.id, entry.icon, entry.title),
                          navigation(
                              'archive-destination',
                              Icons.folder_open_outlined,
                              'Pasta de projetos finalizados'),
                          navigation('history', Icons.history_rounded,
                              'Histórico de envios ao E-Desk'),
                          navigation('edesk', Icons.lock_outline_rounded,
                              'Credenciais E-Desk'),
                          navigation('foto', Icons.photo_camera_outlined,
                              'Alterar foto de perfil'),
                        ]),
                        waves: true))),
            TextButton.icon(
                onPressed: () => open('logout'),
                icon: Icon(Icons.logout_rounded,
                    color: AppPalette.danger, size: 18),
                label: Text('Sair da conta',
                    style: TextStyle(color: AppPalette.danger))),
          ]);
          return Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                child: Row(children: [
                  if (!wide)
                    Expanded(
                        child: Text('Configurações',
                            style: TextStyle(
                                color: AppPalette.text,
                                fontSize: 20,
                                fontWeight: FontWeight.bold)))
                  else
                    const Spacer(),
                  IconButton(
                      tooltip: 'Fechar configurações',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded)),
                ])),
            Expanded(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            SizedBox(
                                width: constraints.maxWidth >= 1200 ? 280 : 235,
                                child: Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(20, 0, 0, 12),
                                    child: sidebar)),
                            Expanded(child: content),
                          ])
                    : Column(children: [
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(children: [
                              Expanded(
                                  child: TextButton.icon(
                                      onPressed: () => open('foto'),
                                      icon: const Icon(
                                          Icons.photo_camera_outlined),
                                      label: const Text('Foto de perfil'))),
                              TextButton(
                                  onPressed: () => open('logout'),
                                  child: const Text('Sair')),
                            ])),
                        Expanded(child: content),
                      ])),
          ]);
        })));
  }
}
