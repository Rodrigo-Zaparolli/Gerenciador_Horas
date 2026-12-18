import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/orientations/orientation_document.dart';

void main() {
  test('legacy documents keep images and extra fields without manual migration',
      () {
    final d = OrientationDocument.fromJson({
      'id': 'old',
      'titulo': 'Instalação',
      'texto': 'Configuração',
      'imagens': ['data:image/png;base64,AA=='],
      'posX': 45,
      'expandido': false
    });
    expect(d.pdfs, isEmpty);
    expect(d.category, 'Geral');
    expect(d.pinned, false);
    expect(d.copy().toJson()['imagens'], d.images);
    expect(d.toJson()['posX'], 45);
    expect(d.toJson()['expandido'], false);
  });
  test('search includes body and PDF names ignoring accents and case', () {
    final d = OrientationDocument(
        id: 'a',
        title: 'Implantação',
        text: 'Revise a configuração',
        pdfs: [
          const OrientationPdf(
              name: 'Medição TÉCNICA.pdf',
              reference: 'firebase-storage://file',
              size: 120)
        ]);
    expect(d.matches('IMPLANTACAO'), true);
    expect(d.matches('configuracao'), true);
    expect(d.matches('medicao tecnica'), true);
    expect(d.matches('ausente'), false);
    expect(d.toJson()['pdfs'].first.containsKey('bytes'), false);
  });
  test('PDF validates signature, extension, MIME and configurable size limit',
      () {
    final bytes = Uint8List.fromList(utf8.encode('%PDF-1.7\nfixture'));
    validateOrientationPdf('manual.PDF', bytes, mimeType: 'application/pdf');
    expect(() => validateOrientationPdf('fake.pdf', Uint8List.fromList([1, 2])),
        throwsFormatException);
    expect(() => validateOrientationPdf('manual.txt', bytes),
        throwsFormatException);
    expect(
        () =>
            validateOrientationPdf('manual.pdf', bytes, mimeType: 'image/png'),
        throwsFormatException);
    expect(
        () => validateOrientationPdf(
            'grande.pdf', Uint8List(orientationPdfMaxBytes + 1)),
        throwsA(isA<FormatException>()
            .having((e) => e.message, 'message', contains('passa de 10 MB'))));
  });
  test('draft attachments and pin changes do not mutate the saved document',
      () {
    final saved = OrientationDocument(id: 'a', title: 'A', images: ['old']);
    final draft = saved.copy()..pinned = true;
    draft.images.clear();
    expect(saved.pinned, false);
    expect(saved.images, ['old']);
  });
}
