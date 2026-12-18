import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

class OrientationPdfView extends StatelessWidget {
  const OrientationPdfView({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) => PdfPreview(
      build: (_) async => bytes,
      allowPrinting: false,
      allowSharing: false,
      canChangeOrientation: false,
      canChangePageFormat: false);
}

class OrientationDropZone extends StatelessWidget {
  const OrientationDropZone(
      {super.key,
      required this.onFile,
      required this.onError,
      required this.maxFileBytes});
  final int maxFileBytes;
  final Future<void> Function(String, String, Uint8List) onFile;
  final void Function(String) onError;
  @override
  Widget build(BuildContext context) => const Padding(
      padding: EdgeInsets.all(16),
      child: Text('Use Escolher arquivos para adicionar imagens e PDFs.'));
}

Future<void> openOrientationPdf(Uint8List bytes, String name,
    {bool download = false}) async {
  await Printing.sharePdf(bytes: bytes, filename: name);
}
