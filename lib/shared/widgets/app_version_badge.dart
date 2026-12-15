import 'package:flutter/material.dart';

/// Uses the running binary's build constants, never the remote/latest release.
class AppVersionBadge extends StatelessWidget {
  const AppVersionBadge(
      {super.key,
      this.displayVersion = const String.fromEnvironment('APP_DISPLAY_VERSION',
          defaultValue: 'V02'),
      this.version = const String.fromEnvironment('FLUTTER_BUILD_NAME',
          defaultValue: '1.0.2'),
      this.release = const String.fromEnvironment('WEB_RELEASE'),
      this.buildNumber = const String.fromEnvironment('FLUTTER_BUILD_NUMBER',
          defaultValue: '3')});
  final String version, release, buildNumber, displayVersion;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Tooltip(
        message:
            'Versão em uso: $version+$buildNumber\n${release.isEmpty ? 'Compilação local' : 'Publicação: $release'}',
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
                color: c.primary.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: c.primary.withValues(alpha: .22))),
            child: Text(displayVersion,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 8,
                    height: 1,
                    color: c.onSurfaceVariant,
                    fontWeight: FontWeight.w600))));
  }
}
