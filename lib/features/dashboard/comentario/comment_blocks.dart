import 'package:flutter_quill/flutter_quill.dart' as quill;

import '../../edesk/comment_delta_html.dart' show commentDefaultFontSize;

// Pure conversions between the Quill document and the block maps used by the
// comment modal. They were local closures inside ComentarioModal.show and
// depend only on their arguments.

String commentImageDataUri(String imagem) {
  final valor = imagem.trim();
  if (valor.startsWith('data:')) return valor;
  return 'data:image/png;base64,$valor';
}

String commentQuillFontSize(dynamic valor) {
  final tamanho = double.tryParse(valor?.toString() ?? '');
  if (tamanho != null) return tamanho.toString();
  switch (valor) {
    case 'small':
      return '10';
    case 'large':
      return '18';
    case 'huge':
      return '24';
    default:
      return commentDefaultFontSize.toString();
  }
}

String commentQuillColor(dynamic valor) {
  final cor = valor?.toString().replaceFirst('#', '') ?? '';
  return 'ff${cor.length >= 6 ? cor.substring(cor.length - 6) : '111827'}';
}

List<Map<String, String>> commentBlocksFromDocument(quill.Document document) {
  final resultado = <Map<String, String>>[];
  final operacoes = document.toDelta().toJson();

  for (final operacao in operacoes) {
    final dados = Map<String, dynamic>.from(operacao as Map);
    final inserir = dados['insert'];
    final atributos = dados['attributes'] is Map
        ? Map<String, dynamic>.from(dados['attributes'] as Map)
        : <String, dynamic>{};

    if (inserir is String) {
      if (inserir.isEmpty) continue;

      resultado.add({
        'tipo': 'texto',
        'valor': inserir,
        'fonte': atributos['font']?.toString() ?? 'Roboto',
        'tamanho': commentQuillFontSize(atributos['size']),
        'negrito': (atributos['bold'] == true).toString(),
        'italico': (atributos['italic'] == true).toString(),
        'sublinhado': (atributos['underline'] == true).toString(),
        'tachado': (atributos['strike'] == true).toString(),
        'alinhamento': atributos['align']?.toString() ?? 'left',
        'cor': commentQuillColor(atributos['color']),
      });
      continue;
    }

    if (inserir is Map && inserir['image'] is String) {
      final origem = inserir['image'] as String;
      final imagem = origem.startsWith('data:') && origem.contains(',')
          ? origem.substring(origem.indexOf(',') + 1)
          : origem;
      resultado.add({
        'tipo': 'imagem',
        'valor': imagem,
        'inline': 'true',
        'estiloImagem': atributos['style']?.toString() ?? '',
      });
    }
  }

  return resultado;
}

List<dynamic> commentDeltaFromBlocks(List<Map<String, String>> blocos) {
  final operacoes = <Map<String, dynamic>>[];

  void inserirTexto(String texto, Map<String, dynamic>? atributos) {
    if (texto.isEmpty) return;
    operacoes.add({
      'insert': texto,
      if (atributos != null && atributos.isNotEmpty)
        'attributes': atributos,
    });
  }

  bool terminaComQuebra() {
    if (operacoes.isEmpty) return true;
    final ultimo = operacoes.last['insert'];
    return ultimo is String && ultimo.endsWith('\n');
  }

  for (final bloco in blocos) {
    if (bloco['tipo'] == 'texto') {
      final atributos = <String, dynamic>{
        if (bloco['negrito'] == 'true') 'bold': true,
        if (bloco['italico'] == 'true') 'italic': true,
        if (bloco['sublinhado'] == 'true') 'underline': true,
        if (bloco['tachado'] == 'true') 'strike': true,
        if ((bloco['fonte'] ?? 'Roboto') != 'Roboto')
          'font': bloco['fonte'],
        if ((bloco['alinhamento'] ?? 'left') != 'left')
          'align': bloco['alinhamento'],
      };
      final tamanho = double.tryParse(bloco['tamanho'] ?? '');
      if (tamanho != null) atributos['size'] = tamanho.toString();
      final cor = bloco['cor'] ?? '';
      if (cor.length >= 6) {
        atributos['color'] = '#${cor.substring(cor.length - 6)}';
      }
      inserirTexto(bloco['valor'] ?? '', atributos);
      continue;
    }

    if (bloco['tipo'] == 'imagem') {
      final imagem = (bloco['valor'] ?? '').trim();
      if (imagem.isEmpty) continue;

      if (!terminaComQuebra()) inserirTexto('\n', null);
      final rotulo = bloco['rotuloInline'] ?? '';
      inserirTexto(rotulo, null);
      operacoes.add({
        'insert':
            quill.BlockEmbed.image(commentImageDataUri(imagem)).toJson(),
      });
      inserirTexto('\n', null);
    }
  }

  if (!terminaComQuebra()) inserirTexto('\n', null);
  if (operacoes.isEmpty) inserirTexto('\n', null);
  return operacoes;
}
