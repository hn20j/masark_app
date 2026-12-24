import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masarak/services/cv_storage_repository.dart';
import 'package:masarak/services/data_export_service.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  test('creates and shares JSON when the account has no CV', () async {
    XFile? sharedFile;
    final service = DataExportService(
      cvStorageRepository: _FakeCvStorageRepository(),
      shareFile: (file, _) async {
        sharedFile = file;
        return const ShareResult('selected', ShareResultStatus.success);
      },
    );

    final result = await service.exportAndShare(
      userData: _userData(),
      settings: const {'languageCode': 'ar', 'themeMode': 'dark'},
    );

    expect(result.fileName, endsWith('.json'));
    expect(result.wasDismissed, isFalse);
    expect(sharedFile, isNotNull);
    final exported = jsonDecode(utf8.decode(await sharedFile!.readAsBytes()))
        as Map<String, dynamic>;
    expect(exported['account']['uid'], 'user-1');
    expect(exported['savedJobs'], isEmpty);
    expect(exported['jobAlerts'], isEmpty);
    expect(exported['applications'], isEmpty);
    expect(exported['settings']['languageCode'], 'ar');
  });

  test('includes the current user CV in a ZIP export', () async {
    const cvPath = 'users/user-1/cv/resume.pdf';
    final cvBytes = Uint8List.fromList([37, 80, 68, 70, 45, 49]);
    final storage = _FakeCvStorageRepository(
      files: {cvPath: cvBytes},
    );
    XFile? sharedFile;
    final service = DataExportService(
      cvStorageRepository: storage,
      shareFile: (file, _) async {
        sharedFile = file;
        return const ShareResult('selected', ShareResultStatus.success);
      },
    );

    final result = await service.exportAndShare(
      userData: _userData(
        account: {
          'uid': 'user-1',
          'email': 'user@example.com',
          'cvFileName': 'resume.pdf',
          'cvStoragePath': cvPath,
          'cvFileSize': cvBytes.length,
        },
      ),
      settings: const {'languageCode': 'en'},
    );

    expect(result.fileName, endsWith('.zip'));
    expect(storage.requestedUid, 'user-1');
    expect(storage.requestedPath, cvPath);
    final archive = ZipDecoder().decodeBytes(await sharedFile!.readAsBytes());
    final jsonFile = archive.findFile('data.json')!;
    final cvFile = archive.findFile('attachments/resume.pdf')!;
    final exported =
        jsonDecode(utf8.decode(jsonFile.readBytes()!)) as Map<String, dynamic>;
    expect(exported['attachments'].single['sizeBytes'], cvBytes.length);
    expect(cvFile.readBytes(), cvBytes);
  });

  test('rejects a CV path that belongs to another user', () async {
    final storage = _FakeCvStorageRepository();
    var shareWasCalled = false;
    final service = DataExportService(
      cvStorageRepository: storage,
      shareFile: (_, __) async {
        shareWasCalled = true;
        return const ShareResult('selected', ShareResultStatus.success);
      },
    );

    await expectLater(
      service.exportAndShare(
        userData: _userData(
          account: {
            'uid': 'user-1',
            'cvFileName': 'resume.pdf',
            'cvStoragePath': 'users/user-2/cv/resume.pdf',
          },
        ),
        settings: const {},
      ),
      throwsA(isA<StateError>()),
    );
    expect(storage.requestedPath, isNull);
    expect(shareWasCalled, isFalse);
  });

  test('fails clearly when export records are malformed', () async {
    final service = DataExportService(
      cvStorageRepository: _FakeCvStorageRepository(),
    );

    await expectLater(
      service.exportAndShare(
        userData: {
          'account': {'uid': 'user-1'}
        },
        settings: const {},
      ),
      throwsA(isA<FormatException>()),
    );
  });
}

Map<String, dynamic> _userData({
  Map<String, dynamic>? account,
}) =>
    {
      'account': account ?? {'uid': 'user-1', 'email': 'user@example.com'},
      'savedJobs': <Map<String, dynamic>>[],
      'jobAlerts': <Map<String, dynamic>>[],
      'applications': <Map<String, dynamic>>[],
    };

class _FakeCvStorageRepository implements CvStorageRepository {
  _FakeCvStorageRepository({this.files = const {}});

  final Map<String, Uint8List> files;
  String? requestedUid;
  String? requestedPath;

  @override
  Future<Uint8List> download({
    required String uid,
    required String storagePath,
  }) async {
    requestedUid = uid;
    requestedPath = storagePath;
    final bytes = files[storagePath];
    if (bytes == null) throw StateError('CV file not found.');
    return bytes;
  }

  @override
  Future<String> upload({
    required String uid,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) =>
      throw UnimplementedError();
}
