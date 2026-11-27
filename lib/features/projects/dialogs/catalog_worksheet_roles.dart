/// The schedule summary and task checklist have different worksheet roles.
String catalogChecklistSheet(Map<String, String> settings) {
  final chosen = settings['catalogChecklistSheet']?.trim() ?? '';
  if (chosen.isEmpty) return 'Cronograma Treinamento Catalog';
  return chosen;
}

List<String> catalogChecklistOptions(Iterable<String> available) =>
    available.toSet().toList();

Set<String> configuredCatalogGuides(Map<String, String> settings) =>
    settings['catalogEnabled'] == 'true' &&
            settings['catalogSource'] != 'external'
        ? {
            settings['catalogSheet'] ?? 'Cronograma Treinamento Catalog',
            catalogChecklistSheet(settings)
          }
        : {};
