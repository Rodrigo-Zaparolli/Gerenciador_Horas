import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../core/platform/native_file_transport.dart';

/// Build identity is the fallback; a running local service supplies its own label.
class AppVersionBadge extends StatefulWidget {
  const AppVersionBadge(
      {super.key,
      this.displayVersion = const String.fromEnvironment('APP_DISPLAY_VERSION',
          defaultValue: 'V02'),
      this.version = const String.fromEnvironment('FLUTTER_BUILD_NAME',
          defaultValue: '1.0.2'),
      this.release = const String.fromEnvironment('WEB_RELEASE'),
      this.buildNumber = const String.fromEnvironment('FLUTTER_BUILD_NUMBER',
          defaultValue: '3'),
      this.localProbe});
  final String version, release, buildNumber, displayVersion;
  final Future<Map<String, dynamic>> Function()? localProbe;
  @override
  State<AppVersionBadge> createState() => _AppVersionBadgeState();
}

class _AppVersionBadgeState extends State<AppVersionBadge>
    with WidgetsBindingObserver {
  Timer? timer;
  String? localLabel, localPackage;
  bool probing = false;
  @override
  void initState() {
    super.initState();
    if (widget.localProbe != null || Firebase.apps.isNotEmpty) {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(probe());
      });
      timer = Timer.periodic(const Duration(seconds: 15), (_) => probe());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(probe());
  }

  Future<void> probe() async {
    if (probing || !mounted) return;
    probing = true;
    String? label, number;
    try {
      final result = await (widget.localProbe?.call() ??
              nativeFileRequest({'action': 'health', 'interactive': false}))
          .timeout(const Duration(seconds: 3));
      final data = result['data'];
      if (result['status'] == 200 &&
          data is Map &&
          data['status'] == 'ok' &&
          data['service'] == 'gerenciador-horas-edesk' &&
          const ['local', 'central', 'files-only'].contains(data['mode'])) {
        final display = data['integrationDisplayVersion'];
        final package = data['integrationPackageNumber']?.toString() ??
            RegExp(r'(\d+)$')
                .firstMatch(data['integrationPackageVersion']?.toString() ?? '')
                ?.group(1);
        if (display is String &&
            RegExp(r'^V[0-9]{2,6}(R[0-9]{1,3})?$').hasMatch(display) &&
            package != null &&
            RegExp(r'^[1-9][0-9]{0,5}$').hasMatch(package)) {
          label = display;
          number = package;
        }
      }
    } catch (_) {
      /* Offline/permission is not evidence of an activated version. */
    } finally {
      probing = false;
      if (mounted && (localLabel != label || localPackage != number)) {
        setState(() {
          localLabel = label;
          localPackage = number;
        });
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Tooltip(
        message: 'Versão em uso: ${widget.version}+${widget.buildNumber}\n'
            '${widget.release.isEmpty ? 'Compilação local' : 'Publicação: ${widget.release}'}'
            '${localLabel == null ? '' : '\nIntegração local: $localLabel (pacote $localPackage)'}',
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
                color: c.primary.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: c.primary.withValues(alpha: .22))),
            child: Text(localLabel ?? widget.displayVersion,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 8,
                    height: 1,
                    color: c.onSurfaceVariant,
                    fontWeight: FontWeight.w600))));
  }
}
