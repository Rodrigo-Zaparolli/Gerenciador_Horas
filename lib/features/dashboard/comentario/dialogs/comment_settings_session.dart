part of 'comment_settings_dialog.dart';

/// Private draft copies belong to one settings dialog, never to another session.
class _CommentSettingsSession {
  _CommentSettingsSession(
      this.parentContext,
      this.etiquetasComentario,
      this.camposExcelPorEtiqueta,
      this.modelosDescricao,
      this.etiquetaSelecionada,
      this.salvarConfiguracoesComentariosEdesk,
      this.onSaved);
  final BuildContext parentContext;
  final List<String> etiquetasComentario;
  final Map<String, List<Map<String, String>>> camposExcelPorEtiqueta;
  final List<Map<String, String>> modelosDescricao;
  final String etiquetaSelecionada;
  final SaveCommentSettings salvarConfiguracoesComentariosEdesk;
  final void Function(List<String>, Map<String, List<Map<String, String>>>,
      List<Map<String, String>>) onSaved;
  late final List<String> etiquetasTemp;
  late final Map<String, List<Map<String, String>>> camposTemp;
  late final List<Map<String, String>> modelosTemp;
  late int abaSelecionada;
  late String etiquetaConfiguracaoSelecionada;
  late bool salvandoConfiguracoes;
  late Offset offsetConfiguracoes;
  Future<void> open() async {
    etiquetasTemp = List<String>.from(etiquetasComentario);
    camposTemp = <String, List<Map<String, String>>>{
      for (final entry in camposExcelPorEtiqueta.entries)
        entry.key: entry.value
            .map((campo) => <String, String>{
                  'nome': campo['nome'] ?? '',
                  'intervalo': campo['intervalo'] ?? ''
                })
            .toList()
    };
    modelosTemp = modelosDescricao
        .map((modelo) => <String, String>{
              'nome': modelo['nome'] ?? '',
              'conteudo': modelo['conteudo'] ?? ''
            })
        .toList();
    for (final etiqueta in etiquetasTemp) {
      camposTemp.putIfAbsent(
        etiqueta,
        () => <Map<String, String>>[],
      );
    }
    abaSelecionada = 0;
    etiquetaConfiguracaoSelecionada =
        etiquetasTemp.contains(etiquetaSelecionada)
            ? etiquetaSelecionada
            : (etiquetasTemp.isNotEmpty ? etiquetasTemp.first : '');
    salvandoConfiguracoes = false;
    offsetConfiguracoes = Offset.zero;
    await _openSettingsWorkspace();
  }
}
