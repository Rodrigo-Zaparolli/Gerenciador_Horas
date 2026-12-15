part of '../comentario_modal.dart';

/// Original attachments subtree, with explicit captured inputs.
extension _CommentWorkspaceAttachments on _CommentSession {
  Widget _buildCommentAttachments(
          {required BuildContext dialogContext,
          required void Function(void Function()) setDialogState}) =>
      CommentAttachmentStrip(
        count: imagensBase64.length,
        child: SizedBox(
          // Faixa horizontal compacta; a rolagem permanece somente horizontal.
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imagensBase64.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == imagensBase64.length) {
                return InkWell(
                  onTap: () => selecionarImagem(
                    dialogContext,
                    setDialogState,
                  ),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    width: 76,
                    decoration: BoxDecoration(
                      color: AppPalette.surface,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: CoresApp.borda),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          color: CoresApp.textoSecundario,
                          size: 24,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Adicionar',
                          style: TextStyle(
                            color: CoresApp.textoSecundario,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final imagem = imagensBase64[index];
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      width: 96,
                      height: 70,
                      color: const Color(0xFF0F1724),
                      child: Image.memory(
                        base64Decode(imagem),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: CoresApp.textoSecundario,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: InkWell(
                      onTap: () {
                        setDialogState(() {
                          removerImagemDoComentario(imagem);
                        });
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: const Color(0xCC263244),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: AppPalette.text,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
}
