part of '../comentario_modal.dart';

/// Generates the original PNG used by the editor and the E-Desk payload.
Future<String> gerarIndicadorBase64(
  Color cor,
  double largura,
  double altura,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = cor;
  final rect = Rect.fromLTWH(0, 0, largura, altura);

  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, const Radius.circular(2)),
    paint,
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(
    largura.round().clamp(1, 1000),
    altura.round().clamp(1, 500),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();

  if (bytes == null) {
    throw Exception('Não foi possível gerar o indicador.');
  }

  return base64Encode(bytes.buffer.asUint8List());
}
