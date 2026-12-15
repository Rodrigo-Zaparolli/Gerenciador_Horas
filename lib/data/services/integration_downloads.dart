class IntegrationDownloads {
  const IntegrationDownloads(
      {required this.version,
      required this.updatePath,
      required this.completePath, this.displayVersion});
  final String version, updatePath, completePath;
  final String? displayVersion;
  String get versionLabel => displayVersion ?? 'v$version';

  /// Rotulo exibido: V01, V02 ou com revisao (V01R1). O numero real continua em `version`.
  static final displayVersionPattern = RegExp(r'^V[0-9]{2,6}(R[0-9]{1,3})?$');

  static IntegrationDownloads? fromJson(dynamic value) {
    if (value is! Map) return null;
    final version = value['version'];
    final update = value['updateUrl'];
    final complete = value['completeUrl'];
    if (version is! String || !RegExp(r'^[1-9][0-9]*$').hasMatch(version)) {
      return null;
    }
    bool valid(dynamic path) {
      if (path is! String ||
          !RegExp(r'^/downloads/[A-Za-z0-9._-]+\.zip$').hasMatch(path)) {
        return false;
      }
      return path.endsWith('-$version.zip') || path.endsWith('-v$version.zip');
    }

    if (!valid(update) || !valid(complete)) return null;
    return IntegrationDownloads(
        version: version, updatePath: update, completePath: complete,
        displayVersion: value['displayVersion'] is String && displayVersionPattern.hasMatch(value['displayVersion']) ? value['displayVersion'] : null);
  }
}
