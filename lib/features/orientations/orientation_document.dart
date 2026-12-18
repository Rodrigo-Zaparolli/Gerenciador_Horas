import 'dart:typed_data';

const orientationPdfMaxBytes = 10 * 1024 * 1024;

String orientationSearchKey(String text) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  var result = text.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    result = result.replaceAll(from[i], to[i]);
  }
  return result.replaceAll(RegExp(r'[\u0300-\u036f]'), '');
}

class OrientationPdf {
  const OrientationPdf(
      {required this.name,
      required this.reference,
      required this.size,
      this.pages,
      this.sharepointUrl,
      this.sha256});
  final String name, reference;
  final int size;
  final int? pages;
  final String? sharepointUrl, sha256;
  bool get isSharePoint => Uri.tryParse(reference)?.scheme == 'sharepoint-pdf';
  Map<String, dynamic> toJson() => {
        'name': name,
        'reference': reference,
        'size': size,
        if (pages != null) 'pages': pages,
        if (sharepointUrl != null) 'sharepointUrl': sharepointUrl,
        if (sha256 != null) 'sha256': sha256,
      };
  factory OrientationPdf.fromJson(Map<String, dynamic> data) => OrientationPdf(
      name: data['name'] as String? ?? 'Documento.pdf',
      reference: data['reference'] as String? ?? '',
      size: (data['size'] as num?)?.toInt() ?? 0,
      pages: (data['pages'] as num?)?.toInt(),
      sharepointUrl: data['sharepointUrl'] as String?,
      sha256: data['sha256'] as String?);
}

class OrientationDocument {
  OrientationDocument(
      {required this.id,
      required this.title,
      this.text = '',
      this.category = 'Geral',
      this.pinned = false,
      this.updatedAt,
      List<String>? images,
      List<OrientationPdf>? pdfs,
      Map<String, dynamic>? legacy})
      : images = List.of(images ?? []),
        pdfs = List.of(pdfs ?? []),
        legacy = legacy ?? {};
  final String id;
  String title, text, category;
  bool pinned;
  DateTime? updatedAt;
  final List<String> images;
  final List<OrientationPdf> pdfs;
  final Map<String, dynamic> legacy;
  factory OrientationDocument.fromJson(Map<String, dynamic> data) {
    final rawDate = data['updatedAt'];
    DateTime? date;
    if (rawDate is String) date = DateTime.tryParse(rawDate);
    if (rawDate is num) {
      date = DateTime.fromMillisecondsSinceEpoch(rawDate.toInt());
    }
    return OrientationDocument(
        id: data['id'].toString(),
        title: data['titulo'] as String? ?? 'Orientação',
        text: data['texto'] as String? ?? '',
        category: data['category'] as String? ?? 'Geral',
        pinned: data['pinned'] == true,
        updatedAt: date,
        images: (data['imagens'] as List? ?? []).whereType<String>().toList(),
        pdfs: (data['pdfs'] as List? ?? [])
            .whereType<Map>()
            .map((p) => OrientationPdf.fromJson(Map<String, dynamic>.from(p)))
            .toList(),
        legacy: Map.of(data));
  }
  Map<String, dynamic> toJson() => {
        ...legacy,
        'id': id,
        'titulo': title,
        'texto': text,
        'category': category,
        'pinned': pinned,
        'updatedAt': updatedAt?.toIso8601String(),
        'imagens': images,
        'pdfs': pdfs.map((p) => p.toJson()).toList()
      };
  OrientationDocument copy() => OrientationDocument.fromJson(toJson());
  bool matches(String query) => orientationSearchKey(
          '$title\n$text\n${pdfs.map((p) => p.name).join('\n')}')
      .contains(orientationSearchKey(query.trim()));
}

void validateOrientationPdf(String name, Uint8List bytes, {String? mimeType}) {
  if (bytes.length > orientationPdfMaxBytes) {
    throw FormatException(
        '"$name" passa de ${orientationPdfMaxBytes ~/ (1024 * 1024)} MB. Reduza o arquivo e tente de novo.');
  }
  if (!name.toLowerCase().endsWith('.pdf') ||
      (mimeType != null &&
          mimeType.isNotEmpty &&
          mimeType != 'application/pdf') ||
      bytes.length < 5 ||
      String.fromCharCodes(bytes.take(5)) != '%PDF-') {
    throw FormatException('"$name" não é um PDF válido (application/pdf).');
  }
}
