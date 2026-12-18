import 'dart:typed_data';
import 'dart:convert';
import '../../data/services/firebase_service.dart';
import '../../data/services/project_storage_service.dart';
import 'orientation_document.dart';
import 'orientation_destination.dart';

abstract class OrientationRepository {
  Future<List<OrientationDocument>> load();
  Future<void> save(OrientationDocument document);
  Future<void> delete(String id);
  Future<OrientationPdf> uploadPdf(String id, String name, Uint8List bytes);
  Future<Uint8List> readPdf(OrientationPdf pdf);
  Future<void> removePdf(OrientationPdf pdf);
}

class FirebaseOrientationRepository
    implements OrientationRepository, OrientationDestinationRepository {
  final FirebaseService _database = FirebaseService();
  final ProjectStorageService _files = ProjectStorageService();
  final OrientationDestinationService destinations =
      OrientationDestinationService(
          store: FirebaseOrientationDestinationStore());
  @override
  Future<OrientationDestination?> loadDestination() =>
      destinations.loadDestination();
  @override
  Future<OrientationDestination?> configureDestination(String url) =>
      destinations.configureDestination(url);
  @override
  Future<bool> bindPdfDestination(OrientationPdf pdf) =>
      destinations.bindPdfDestination(pdf);
  @override
  Future<List<OrientationDocument>> load() async {
    destinations.checkOwner();
    final data = await _database.getOrientacoes();
    destinations.checkOwner();
    return data.map(OrientationDocument.fromJson).toList();
  }

  @override
  Future<void> save(OrientationDocument document) async {
    destinations.checkOwner();
    await _database.saveOrientacao(document.id, document.toJson());
    destinations.checkOwner();
  }

  @override
  Future<void> delete(String id) async {
    destinations.checkOwner();
    await _database.deleteOrientacao(id);
    destinations.checkOwner();
  }

  @override
  Future<OrientationPdf> uploadPdf(
      String id, String name, Uint8List bytes) async {
    validateOrientationPdf(name, bytes);
    final destination = await destinations.loadDestination();
    if (destination == null) {
      throw const OrientationDestinationException(
          'Configure sua pasta sincronizada do SharePoint em Pasta dos PDFs antes de anexar.');
    }
    final result = await destinations.call('orientation-upload', data: {
      'folderId': destination.folderId,
      'documentId': id,
      'name': name,
      'mimeType': 'application/pdf',
      'base64': base64Encode(bytes)
    });
    return OrientationPdf(
        name: name,
        reference: result['reference'] as String,
        size: bytes.length,
        sharepointUrl: result['sharepointUrl'] as String,
        sha256: result['sha256'] as String);
  }

  @override
  Future<Uint8List> readPdf(OrientationPdf pdf) async {
    destinations.checkOwner();
    if (!pdf.isSharePoint) {
      final bytes = await _files.downloadBytes(pdf.reference);
      destinations.checkOwner();
      return bytes;
    }
    final result = await destinations.call('orientation-read',
        reference: pdf.reference, data: {'sha256': pdf.sha256});
    return base64Decode(result['base64'] as String);
  }

  @override
  Future<void> removePdf(OrientationPdf pdf) async {
    destinations.checkOwner();
    if (!pdf.isSharePoint) {
      await _files.deleteFile(pdf.reference);
      destinations.checkOwner();
      return;
    }
    await destinations.call('orientation-delete',
        reference: pdf.reference, data: {'sha256': pdf.sha256});
  }
}
