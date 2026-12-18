// Isolated UI fixture: no Firebase initialization, credentials or production writes.
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pdf;
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';
import 'package:gerenciador_horas/features/orientations/orientacao_screen.dart';
import 'package:gerenciador_horas/features/orientations/orientation_document.dart';
import 'package:gerenciador_horas/features/orientations/orientation_repository.dart';

class PreviewOrientations implements OrientationRepository {
  PreviewOrientations(this.bytes);
  final Uint8List bytes;
  late final documents = [
    OrientationDocument(
        id: 'guide',
        title: 'Guia de implantação',
        category: 'Implantação',
        pinned: true,
        updatedAt: DateTime(2026, 12, 18),
        text:
            'Prepare a reunião de abertura e confirme o cronograma com o cliente.\n\n'
            '1. Revise a configuração do sistema.\n2. Confira a biblioteca e os materiais.\n3. Registre os próximos passos no E-Desk.',
        pdfs: [
          OrientationPdf(
              name: 'Manual de implantação.pdf',
              reference: 'fixture/manual',
              size: bytes.length,
              pages: 3),
          OrientationPdf(
              name: 'Conferência técnica.pdf',
              reference: 'fixture/check',
              size: bytes.length,
              pages: 3)
        ]),
    OrientationDocument(
        id: 'pdf',
        title: 'Documentação técnica',
        category: 'Documentos',
        updatedAt: DateTime(2026, 12, 17),
        pdfs: [
          OrientationPdf(
              name: 'Referência do projeto.pdf',
              reference: 'fixture/reference',
              size: bytes.length,
              pages: 3)
        ]),
    OrientationDocument(
        id: 'support',
        title: 'Atendimento e acompanhamento',
        category: 'Equipe',
        updatedAt: DateTime(2026, 12, 16),
        text:
            'Revise as orientações quando o processo mudar. Mantenha o cliente informado sobre as próximas entregas.'),
  ];
  final files = <String, Uint8List>{};
  @override
  Future<List<OrientationDocument>> load() async =>
      documents.map((d) => d.copy()).toList();
  @override
  Future<void> save(OrientationDocument d) async {
    documents.removeWhere((e) => e.id == d.id);
    documents.add(d.copy());
  }

  @override
  Future<void> delete(String id) async {
    documents.removeWhere((d) => d.id == id);
  }

  @override
  Future<OrientationPdf> uploadPdf(
      String id, String name, Uint8List data) async {
    final reference = 'fixture/${DateTime.now().microsecondsSinceEpoch}';
    files[reference] = data;
    return OrientationPdf(name: name, reference: reference, size: data.length);
  }

  @override
  Future<Uint8List> readPdf(OrientationPdf pdf) async =>
      files[pdf.reference] ?? bytes;
  @override
  Future<void> removePdf(OrientationPdf pdf) async {
    files.remove(pdf.reference);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final document = pdf.Document();
  for (var page = 1; page <= 3; page++) {
    document.addPage(pdf.Page(
        build: (_) => pdf.Column(children: [
              pdf.Text('Project guide - page $page',
                  style: const pdf.TextStyle(fontSize: 24)),
              pdf.SizedBox(height: 30),
              pdf.Text(
                  'Isolated sample document for validating the PDF viewer.')
            ])));
  }
  final light = Uri.base.queryParameters['theme'] == 'light';
  AppAppearance.instance.value =
      light ? AppVisualTheme.light : AppVisualTheme.prismObsidian;
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: light ? AppTheme.light : AppTheme.dark,
      home: OrientacaoScreen(
          selectedIndex: 4,
          onSelectTab: (_) {},
          userName: 'Prévia',
          showHeader: false,
          repository: PreviewOrientations(await document.save()))));
}
