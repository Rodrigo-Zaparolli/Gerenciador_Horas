/// Accept only actual request/work pages from the supported E-Desk portal.
Uri? edeskProjectLink(String? value) {
  // Links copied from rich text can escape query separators. Preserve opaque
  // E-Desk values; normalize separators only, never reconstruct the URL by ID.
  final text = (value?.trim() ?? '')
      .replaceAll('&amp;', '&')
      .replaceAll(r'\&', '&');
  final uri = Uri.tryParse(text);
  if (uri == null || uri.scheme != 'https' ||
      uri.host.toLowerCase() != 'promob.e-desk.com.br' ||
      uri.userInfo.isNotEmpty || (uri.hasPort && uri.port != 443)) {
    return null;
  }
  const pages = {'/portal/solicitacao.aspx', '/portal/trabalho.aspx',
    '/portal/trabalhoretroativo.aspx'};
  return pages.contains(uri.path.toLowerCase()) && uri.hasQuery ? uri : null;
}
