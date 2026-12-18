import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/native_local_files_service.dart';
import 'orientation_document.dart';

class OrientationDestinationException implements Exception {
  const OrientationDestinationException(this.message);
  final String message;
  @override
  String toString() => message;
}

String canonicalOrientationSharePointUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      !uri.host.endsWith('.sharepoint.com') ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort && uri.port != 443 ||
      value.length > 4096) {
    throw const OrientationDestinationException(
        'Informe o link HTTPS da sua pasta no SharePoint.');
  }
  return Uri(
          scheme: 'https',
          host: uri.host,
          path: uri.path,
          queryParameters: uri.queryParameters['id'] == null
              ? null
              : {'id': uri.queryParameters['id']!})
      .toString();
}

class OrientationDestination {
  const OrientationDestination(
      {required this.folderId, required this.sharepointUrl});
  final String folderId, sharepointUrl;
  factory OrientationDestination.fromJson(Map<String, dynamic> data) {
    final id = data['folderId'];
    if (id is! String || !RegExp(r'^[0-9a-f]{32}$').hasMatch(id)) {
      throw const OrientationDestinationException(
          'Configure sua pasta de PDFs em Pasta dos PDFs.');
    }
    return OrientationDestination(
        folderId: id,
        sharepointUrl: canonicalOrientationSharePointUrl(
            data['sharepointUrl'] as String? ?? ''));
  }
  Map<String, dynamic> toJson() => {
        'provider': 'sharepoint-sync',
        'folderId': folderId,
        'sharepointUrl': sharepointUrl
      };
}

abstract class OrientationDestinationRepository {
  Future<OrientationDestination?> loadDestination();
  Future<OrientationDestination?> configureDestination(String url);
  Future<bool> bindPdfDestination(OrientationPdf pdf);
}

abstract class OrientationDestinationStore {
  String? get currentUserId;
  Future<OrientationDestination?> load(String uid);
  Future<void> save(String uid, OrientationDestination destination);
}

class FirebaseOrientationDestinationStore
    implements OrientationDestinationStore {
  @override
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  void check(String uid) {
    if (currentUserId != uid) {
      throw const OrientationDestinationException(
          'A conta mudou. Abra as orientações novamente.');
    }
  }

  DocumentReference<Map<String, dynamic>> _document(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('configuracoes')
          .doc('orientation_storage');
  @override
  Future<OrientationDestination?> load(String uid) async {
    check(uid);
    final data =
        (await _document(uid).get().timeout(const Duration(seconds: 15)))
            .data();
    check(uid);
    return data == null ? null : OrientationDestination.fromJson(data);
  }

  @override
  Future<void> save(String uid, OrientationDestination destination) async {
    check(uid);
    await _document(uid).set({
      ...destination.toJson(),
      'updatedAt': FieldValue.serverTimestamp()
    }).timeout(const Duration(seconds: 15));
    check(uid);
  }
}

typedef OrientationNativeCall = Future<Map<String, dynamic>> Function(
    String action,
    {String? reference,
    Map<String, dynamic>? documentData});

class OrientationDestinationService
    implements OrientationDestinationRepository {
  OrientationDestinationService(
      {required this.store, OrientationNativeCall? nativeCall})
      : nativeCall = nativeCall ?? NativeLocalFiles.call,
        owner = store.currentUserId ?? '';
  final OrientationDestinationStore store;
  final OrientationNativeCall nativeCall;
  final String owner;
  void checkOwner() {
    if (owner.isEmpty || store.currentUserId != owner) {
      throw const OrientationDestinationException(
          'A conta mudou. Entre novamente para acessar seus PDFs.');
    }
  }

  Future<Map<String, dynamic>> call(String action,
      {String? reference, Map<String, dynamic>? data}) async {
    checkOwner();
    final result =
        await nativeCall(action, reference: reference, documentData: data);
    checkOwner();
    return result;
  }

  @override
  Future<OrientationDestination?> loadDestination() async {
    checkOwner();
    final result = await store.load(owner);
    checkOwner();
    return result;
  }

  @override
  Future<OrientationDestination?> configureDestination(String url) async {
    final canonical = canonicalOrientationSharePointUrl(url);
    final previous = await loadDestination();
    final result = await call('orientation-folder', data: {
      'sharepointUrl': canonical,
      if (previous?.sharepointUrl == canonical) 'folderId': previous!.folderId
    });
    if (result['cancelled'] == true) return null;
    final destination = OrientationDestination.fromJson(result);
    await store.save(owner, destination);
    checkOwner();
    return destination;
  }

  @override
  Future<bool> bindPdfDestination(OrientationPdf pdf) async {
    checkOwner();
    final uri = Uri.tryParse(pdf.reference);
    if (!pdf.isSharePoint ||
        uri?.host != 'local' ||
        uri!.pathSegments.length != 4 ||
        uri.pathSegments.first != owner ||
        pdf.sharepointUrl == null) {
      throw const OrientationDestinationException(
          'Não foi possível identificar a pasta original desse PDF.');
    }
    final result = await call('orientation-folder', data: {
      'folderId': uri.pathSegments[1],
      'sharepointUrl': pdf.sharepointUrl
    });
    return result['cancelled'] != true;
  }
}
