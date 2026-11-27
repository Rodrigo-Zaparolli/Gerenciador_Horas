part of '../comentario_modal.dart';

// Controlador de texto rico e preservação dos intervalos de formatação.
class _ComentarioRichTextController extends TextEditingController {
  final List<_ComentarioFormatoRange> _formatacoes =
      <_ComentarioFormatoRange>[];

  // Formatação ativa para a próxima digitação, no mesmo comportamento do Word.
  // Quando o cursor está apenas posicionado (sem texto selecionado), clicar em
  // Negrito/Itálico/Sublinhado/etc. altera este formato. O texto digitado a
  // partir dali recebe automaticamente a formatação ativa.
  _ComentarioFormato? _formatoDigitacao;

  @override
  set value(TextEditingValue newValue) {
    final textoAnterior = text;
    final textoNovo = newValue.text;

    if (textoAnterior != textoNovo) {
      // Descobre a faixa efetivamente inserida antes de reajustar os ranges.
      var prefixo = 0;
      final limitePrefixo = textoAnterior.length < textoNovo.length
          ? textoAnterior.length
          : textoNovo.length;
      while (prefixo < limitePrefixo &&
          textoAnterior.codeUnitAt(prefixo) == textoNovo.codeUnitAt(prefixo)) {
        prefixo++;
      }

      var sufixo = 0;
      while (sufixo < textoAnterior.length - prefixo &&
          sufixo < textoNovo.length - prefixo &&
          textoAnterior.codeUnitAt(textoAnterior.length - 1 - sufixo) ==
              textoNovo.codeUnitAt(textoNovo.length - 1 - sufixo)) {
        sufixo++;
      }

      final fimInserido = textoNovo.length - sufixo;

      if (_formatacoes.isNotEmpty) {
        _ajustarFormatacoesAposEdicao(textoAnterior, textoNovo);
      }

      // Aplica a formatação ativa somente ao conteúdo novo digitado/colado.
      if (_formatoDigitacao != null && fimInserido > prefixo) {
        _formatacoes.add(
          _ComentarioFormatoRange(
            inicio: prefixo,
            fim: fimInserido,
            formato: _formatoDigitacao!,
          ),
        );
        _normalizarFormatacoes();
      }
    }

    super.value = newValue;
  }

  void aplicarFormatacaoNaSelecao({
    required String fonte,
    required double tamanho,
    required bool negrito,
    required bool italico,
    required bool sublinhado,
    required bool tachado,
    required Color cor,
  }) {
    final selecao = selection;

    final formato = _ComentarioFormato(
      fonte: fonte,
      tamanho: tamanho,
      negrito: negrito,
      italico: italico,
      sublinhado: sublinhado,
      tachado: tachado,
      cor: cor,
    );

    // Comportamento estilo Word:
    // sem seleção, guarda a formatação para tudo que for digitado em seguida.
    if (!selecao.isValid || selecao.isCollapsed) {
      _formatoDigitacao = formato;
      notifyListeners();
      return;
    }

    // Com seleção, aplica imediatamente ao trecho selecionado e também mantém
    // esse formato ativo caso o usuário continue digitando depois da seleção.
    _formatoDigitacao = formato;

    final inicio = selecao.start < selecao.end ? selecao.start : selecao.end;
    final fim = selecao.start < selecao.end ? selecao.end : selecao.start;

    if (inicio < 0 || fim > text.length || inicio >= fim) return;

    // Divide/remaneja intervalos antigos que cruzam a nova seleção.
    final novas = <_ComentarioFormatoRange>[];

    for (final range in _formatacoes) {
      if (range.fim <= inicio || range.inicio >= fim) {
        novas.add(range);
        continue;
      }

      if (range.inicio < inicio) {
        novas.add(
          _ComentarioFormatoRange(
            inicio: range.inicio,
            fim: inicio,
            formato: range.formato,
          ),
        );
      }

      if (range.fim > fim) {
        novas.add(
          _ComentarioFormatoRange(
            inicio: fim,
            fim: range.fim,
            formato: range.formato,
          ),
        );
      }
    }

    novas.add(
      _ComentarioFormatoRange(
        inicio: inicio,
        fim: fim,
        formato: formato,
      ),
    );

    _formatacoes
      ..clear()
      ..addAll(novas);

    _normalizarFormatacoes();
    notifyListeners();
  }

  List<Map<String, String>> criarBlocosParaPersistir({
    required String fontePadrao,
    required double tamanhoPadrao,
    required TextAlign alinhamento,
    required Color corPadrao,
  }) {
    if (text.trim().isEmpty) return <Map<String, String>>[];

    final formatoPadrao = _ComentarioFormato(
      fonte: fontePadrao,
      tamanho: tamanhoPadrao,
      negrito: false,
      italico: false,
      sublinhado: false,
      tachado: false,
      cor: corPadrao,
    );

    final pontos = <int>{0, text.length};
    for (final range in _formatacoes) {
      pontos.add(range.inicio.clamp(0, text.length).toInt());
      pontos.add(range.fim.clamp(0, text.length).toInt());
    }

    final ordenados = pontos.toList()..sort();
    final blocos = <Map<String, String>>[];

    for (var i = 0; i < ordenados.length - 1; i++) {
      final inicio = ordenados[i];
      final fim = ordenados[i + 1];
      if (inicio >= fim) continue;

      final trecho = text.substring(inicio, fim);
      final formato = _formatoNoIndice(inicio) ?? formatoPadrao;

      blocos.add({
        'tipo': 'texto',
        'valor': trecho,
        'fonte': formato.fonte,
        'tamanho': formato.tamanho.toString(),
        'negrito': formato.negrito.toString(),
        'italico': formato.italico.toString(),
        'sublinhado': formato.sublinhado.toString(),
        'tachado': formato.tachado.toString(),
        'alinhamento': alinhamento.name,
        'cor': formato.cor.toARGB32().toRadixString(16).padLeft(8, '0'),
      });
    }

    return blocos;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (text.isEmpty || _formatacoes.isEmpty) {
      return TextSpan(style: style, text: text);
    }

    final children = <InlineSpan>[];
    var cursor = 0;
    final ranges = List<_ComentarioFormatoRange>.from(_formatacoes)
      ..sort((a, b) => a.inicio.compareTo(b.inicio));

    for (final range in ranges) {
      final inicio = range.inicio.clamp(0, text.length).toInt();
      final fim = range.fim.clamp(0, text.length).toInt();

      if (inicio >= fim) continue;

      if (cursor < inicio) {
        children.add(TextSpan(text: text.substring(cursor, inicio)));
      }

      children.add(
        TextSpan(
          text: text.substring(inicio, fim),
          style: range.formato.toTextStyle(),
        ),
      );

      cursor = fim;
    }

    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }

    return TextSpan(style: style, children: children);
  }

  _ComentarioFormato? _formatoNoIndice(int indice) {
    for (final range in _formatacoes.reversed) {
      if (indice >= range.inicio && indice < range.fim) {
        return range.formato;
      }
    }
    return null;
  }

  void _ajustarFormatacoesAposEdicao(String anterior, String novo) {
    var prefixo = 0;
    final limitePrefixo =
        anterior.length < novo.length ? anterior.length : novo.length;

    while (prefixo < limitePrefixo &&
        anterior.codeUnitAt(prefixo) == novo.codeUnitAt(prefixo)) {
      prefixo++;
    }

    var sufixo = 0;
    while (sufixo < anterior.length - prefixo &&
        sufixo < novo.length - prefixo &&
        anterior.codeUnitAt(anterior.length - 1 - sufixo) ==
            novo.codeUnitAt(novo.length - 1 - sufixo)) {
      sufixo++;
    }

    final fimAlteradoAnterior = anterior.length - sufixo;
    final fimAlteradoNovo = novo.length - sufixo;
    final delta = fimAlteradoNovo - fimAlteradoAnterior;
    final ajustadas = <_ComentarioFormatoRange>[];

    for (final range in _formatacoes) {
      if (range.fim <= prefixo) {
        ajustadas.add(range);
        continue;
      }

      if (range.inicio >= fimAlteradoAnterior) {
        ajustadas.add(
          _ComentarioFormatoRange(
            inicio: range.inicio + delta,
            fim: range.fim + delta,
            formato: range.formato,
          ),
        );
        continue;
      }

      // Mantém a parte formatada que ficou antes da edição.
      if (range.inicio < prefixo) {
        ajustadas.add(
          _ComentarioFormatoRange(
            inicio: range.inicio,
            fim: prefixo,
            formato: range.formato,
          ),
        );
      }

      // Mantém a parte formatada que ficou depois da edição.
      if (range.fim > fimAlteradoAnterior) {
        ajustadas.add(
          _ComentarioFormatoRange(
            inicio: fimAlteradoNovo,
            fim: range.fim + delta,
            formato: range.formato,
          ),
        );
      }
    }

    _formatacoes
      ..clear()
      ..addAll(
        ajustadas.where(
          (range) =>
              range.inicio >= 0 &&
              range.fim <= novo.length &&
              range.inicio < range.fim,
        ),
      );

    _normalizarFormatacoes();
  }

  void _normalizarFormatacoes() {
    _formatacoes.sort((a, b) => a.inicio.compareTo(b.inicio));

    if (_formatacoes.length < 2) return;

    final normalizadas = <_ComentarioFormatoRange>[];

    for (final atual in _formatacoes) {
      if (normalizadas.isEmpty) {
        normalizadas.add(atual);
        continue;
      }

      final anterior = normalizadas.last;
      if (anterior.fim == atual.inicio && anterior.formato == atual.formato) {
        normalizadas[normalizadas.length - 1] = _ComentarioFormatoRange(
          inicio: anterior.inicio,
          fim: atual.fim,
          formato: anterior.formato,
        );
      } else {
        normalizadas.add(atual);
      }
    }

    _formatacoes
      ..clear()
      ..addAll(normalizadas);
  }

  @override
  void clear() {
    _formatacoes.clear();
    _formatoDigitacao = null;
    super.clear();
  }
}

