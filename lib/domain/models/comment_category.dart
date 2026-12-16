/// Categories are presentation metadata: sent records remain in their original
/// history collection, with the original publication time and receipt.
bool isVacationComment(Map<String, dynamic> data) {
  final category = data['categoriaComentario']?.toString();
  if (category == 'comunicado_ferias') return true;
  if (category == 'acompanhamento') return false;
  final text = (data['comentario'] ?? data['text'] ?? '')
      .toString()
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final template = (data['modeloDescricao'] ?? '').toString().trim();
  if (RegExp(
          r'^(?:comunicado\s+(?:de\s+)?)?f[ée]rias(?:\s+(?:coletivas|individuais|durante o ano))?$',
          caseSensitive: false)
      .hasMatch(template)) {
    return true;
  }
  // Do not reclassify a progress update merely because it mentions vacations.
  if (RegExp(r'etapa\s+atual\s+do\s+projeto\s*:', caseSensitive: false)
      .hasMatch(text)) {
    return false;
  }
  // Legacy templates did not store a category. Recognize their specific opening,
  // rather than the isolated word "férias" in an ordinary project discussion.
  return RegExp(
          r'^(?:ol[áa][!,.]?\s*)?(?:'
          r'estarei de f[ée]rias (?:entre os dias|no per[ií]odo)|'
          r'informamos que o time de .{1,120}? entrar[áa] em f[ée]rias coletivas)',
          caseSensitive: false)
      .hasMatch(text);
}

Map<String, dynamic> commentCategoryFields(Map<String, dynamic> data) => {
      'categoriaComentario':
          isVacationComment(data) ? 'comunicado_ferias' : 'acompanhamento',
    };
