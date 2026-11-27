part of '../comentario_modal.dart';

// Item visual de cor da fonte; mantém o acompanhamento do tema da biblioteca.
class _CorFonteItem extends StatelessWidget {
  final Color cor;
  final String nome;

  const _CorFonteItem({required this.cor, required this.nome});

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.grey.shade600),
          ),
        ),
        const SizedBox(width: 10),
        Text(nome),
      ],
    );
  }
}
