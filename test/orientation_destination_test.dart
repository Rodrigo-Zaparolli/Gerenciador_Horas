import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/orientations/orientation_destination.dart';
import 'package:gerenciador_horas/features/orientations/orientation_document.dart';

const link =
    'https://example.sharepoint.com/sites/team/Shared%20Documents/Forms/AllItems.aspx?id=%2Fsites%2Fteam%2FShared%20Documents%2Falice&share=private-token';
const idA = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const idB = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

class MemoryDestinationStore implements OrientationDestinationStore {
  String? uid = 'alice';
  final values = <String, OrientationDestination>{};
  final writes = <String>[];
  @override
  String? get currentUserId => uid;
  @override
  Future<OrientationDestination?> load(String owner) async => values[owner];
  @override
  Future<void> save(String owner, OrientationDestination value) async {
    writes.add(owner);
    values[owner] = value;
  }
}

void main() {
  test(
      'destination belongs to each account; paths and sharing tokens are not cloud metadata',
      () async {
    final store = MemoryDestinationStore();
    final service = OrientationDestinationService(
        store: store,
        nativeCall: (action, {reference, documentData}) async => {
              'folderId': idA,
              'sharepointUrl': canonicalOrientationSharePointUrl(
                  documentData!['sharepointUrl']),
              'path': r'C:\Users\Alice\Company'
            });
    await service.configureDestination(link);
    expect(store.writes, ['alice']);
    expect(store.values['alice']!.toJson().containsKey('path'), false);
    expect(
        store.values['alice']!.sharepointUrl, isNot(contains('private-token')));
    store.uid = 'bob';
    final bob = OrientationDestinationService(store: store);
    expect(await bob.loadDestination(), isNull);
    await expectLater(service.loadDestination(),
        throwsA(isA<OrientationDestinationException>()));
  });
  test('same destination on another PC reuses logical ID; cancel keeps config',
      () async {
    final store = MemoryDestinationStore();
    store.values['alice'] = OrientationDestination(
        folderId: idA, sharepointUrl: canonicalOrientationSharePointUrl(link));
    final service = OrientationDestinationService(
        store: store,
        nativeCall: (action, {reference, documentData}) async {
          expect(documentData!['folderId'], idA);
          return {'cancelled': true};
        });
    expect(await service.configureDestination(link), isNull);
    expect(store.values['alice']!.folderId, idA);
    expect(store.writes, isEmpty);
  });
  test(
      'account switch during native selection cannot save configuration in either account',
      () async {
    final store = MemoryDestinationStore();
    final service = OrientationDestinationService(
        store: store,
        nativeCall: (action, {reference, documentData}) async {
          store.uid = 'bob';
          return {
            'folderId': idA,
            'sharepointUrl': canonicalOrientationSharePointUrl(link)
          };
        });
    await expectLater(service.configureDestination(link),
        throwsA(isA<OrientationDestinationException>()));
    expect(store.values, isEmpty);
    expect(store.writes, isEmpty);
  });
  test('rebind an older PDF never changes the active destination', () async {
    final store = MemoryDestinationStore();
    store.values['alice'] = OrientationDestination(
        folderId: idB, sharepointUrl: canonicalOrientationSharePointUrl(link));
    final service = OrientationDestinationService(
        store: store,
        nativeCall: (action, {reference, documentData}) async {
          expect(documentData!['folderId'], idA);
          return {'configured': true};
        });
    final pdf = OrientationPdf(
        name: 'a.pdf',
        size: 30,
        reference: 'sharepoint-pdf://local/alice/$idA/document/file.pdf',
        sharepointUrl: canonicalOrientationSharePointUrl(link));
    expect(await service.bindPdfDestination(pdf), true);
    expect(store.values['alice']!.folderId, idB);
    expect(store.writes, isEmpty);
    await expectLater(
        service.bindPdfDestination(OrientationPdf(
            name: 'b.pdf',
            size: 30,
            reference: 'sharepoint-pdf://local/bob/$idA/document/file.pdf',
            sharepointUrl: link)),
        throwsA(isA<OrientationDestinationException>()));
  });
  test(
      'PDF metadata keeps relative identity and integrity without bytes or local paths',
      () {
    final pdf = OrientationPdf(
        name: 'a.pdf',
        reference: 'sharepoint-pdf://local/alice/$idA/document/file.pdf',
        size: 80,
        sharepointUrl: link,
        sha256: 'fixture');
    final restored = OrientationPdf.fromJson(pdf.toJson());
    expect(restored.isSharePoint, true);
    expect(restored.sha256, 'fixture');
    expect(restored.sharepointUrl, link);
    expect(restored.toJson().containsKey('base64'), false);
  });
}
