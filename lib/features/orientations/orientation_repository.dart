import 'dart:typed_data';
import '../../data/services/firebase_service.dart';
import '../../data/services/project_storage_service.dart';
import 'orientation_document.dart';

abstract class OrientationRepository {
  Future<List<OrientationDocument>> load();
  Future<void> save(OrientationDocument document);
  Future<void> delete(String id);
  Future<OrientationPdf> uploadPdf(String id, String name, Uint8List bytes);
  Future<Uint8List> readPdf(OrientationPdf pdf);
  Future<void> removePdf(OrientationPdf pdf);
}

class FirebaseOrientationRepository implements OrientationRepository {
  final FirebaseService _database = FirebaseService();
  final ProjectStorageService _files = ProjectStorageService();
  @override
  Future<List<OrientationDocument>> load() async =>
      (await _database.getOrientacoes())
          .map(OrientationDocument.fromJson)
          .toList();
  @override
  Future<void> save(OrientationDocument document) =>
      _database.saveOrientacao(document.id, document.toJson());
  @override
  Future<void> delete(String id) => _database.deleteOrientacao(id);
  @override
  Future<OrientationPdf> uploadPdf(
      String id, String name, Uint8List bytes) async {
    validateOrientationPdf(name, bytes);
    final reference = await _files.uploadProjectFile(
        folderReference: _files.projectFolderReference('__orientation__$id'),
        fileName: name,
        bytes: bytes);
    return OrientationPdf(name: name, reference: reference, size: bytes.length);
  }

  @override
  Future<Uint8List> readPdf(OrientationPdf pdf) =>
      _files.downloadBytes(pdf.reference);
  @override
  Future<void> removePdf(OrientationPdf pdf) =>
      _files.deleteFile(pdf.reference);
}
