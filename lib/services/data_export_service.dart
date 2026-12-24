import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';

import 'cv_storage_repository.dart';

typedef ExportShareHandler = Future<ShareResult> Function(
  XFile file,
  String fileName,
);

class DataExportResult {
  const DataExportResult({
    required this.fileName,
    required this.shareStatus,
  });

  final String fileName;
  final ShareResultStatus shareStatus;

  bool get wasDismissed => shareStatus == ShareResultStatus.dismissed;
}

class DataExportService {
  DataExportService({
    required CvStorageRepository cvStorageRepository,
    ExportShareHandler? shareFile,
  })  : _cvStorageRepository = cvStorageRepository,
        _shareFile = shareFile ?? _shareWithPlatform;

  final CvStorageRepository _cvStorageRepository;
  final ExportShareHandler _shareFile;

  Future<DataExportResult> exportAndShare({
    required Map<String, dynamic> userData,
    required Map<String, Object?> settings,
  }) async {
    final account = _requiredRecord(userData, 'account');
    final uid = account['uid'];
    if (uid is! String || uid.isEmpty) {
      throw StateError('The signed-in account ID is missing from the export.');
    }

    final cvPath = account['cvStoragePath'];
    final cvFileName = account['cvFileName'];
    Uint8List? cvBytes;
    String? safeCvFileName;
    if (cvPath is String && cvPath.isNotEmpty) {
      if (cvFileName is! String || cvFileName.trim().isEmpty) {
        throw StateError('The profile has a CV path but no file name.');
      }
      if (!cvPath.startsWith('users/$uid/cv/')) {
        throw StateError('The stored CV path does not belong to this account.');
      }
      safeCvFileName = _safeFileName(cvFileName);
      try {
        cvBytes = await _cvStorageRepository.download(
          uid: uid,
          storagePath: cvPath,
        );
      } on FirebaseException catch (error) {
        final message = switch (error.code) {
          'unavailable' || 'network-request-failed' =>
            'Connect to the internet to download the stored CV.',
          'permission-denied' =>
            'Firebase denied access to the CV for the signed-in account.',
          'object-not-found' => 'The stored CV file could not be found.',
          _ => error.message ?? error.code,
        };
        throw StateError('Could not include the CV in the export: $message');
      }
    } else if (cvFileName is String && cvFileName.trim().isNotEmpty) {
      throw StateError('The profile has a CV name but no storage path.');
    }

    final exportData = <String, Object?>{
      'formatVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'account': account,
      'settings': settings,
      'savedJobs': _records(userData, 'savedJobs'),
      'jobAlerts': _records(userData, 'jobAlerts'),
      'applications': _records(userData, 'applications'),
      'attachments': [
        if (cvBytes != null)
          {
            'fileName': safeCvFileName,
            'archivePath': 'attachments/$safeCvFileName',
            'sizeBytes': cvBytes.length,
          },
      ],
    };
    final jsonBytes = Uint8List.fromList(
      utf8.encode(
        const JsonEncoder.withIndent('  ').convert(_jsonValue(exportData)),
      ),
    );

    late final String fileName;
    late final String mimeType;
    late final Uint8List fileBytes;
    if (cvBytes == null) {
      fileName = _exportFileName('json');
      mimeType = 'application/json';
      fileBytes = jsonBytes;
    } else {
      final archive = Archive()
        ..addFile(ArchiveFile.bytes('data.json', jsonBytes))
        ..addFile(
          ArchiveFile.bytes('attachments/$safeCvFileName', cvBytes),
        );
      final encodedArchive = ZipEncoder().encode(archive);
      if (encodedArchive.isEmpty) {
        throw StateError('The ZIP export file could not be created.');
      }
      fileName = _exportFileName('zip');
      mimeType = 'application/zip';
      fileBytes = Uint8List.fromList(encodedArchive);
    }

    if (fileBytes.isEmpty) {
      throw StateError('The export file is empty and cannot be shared.');
    }

    final file = XFile.fromData(
      fileBytes,
      mimeType: mimeType,
      name: fileName,
    );
    final shareResult = await _shareFile(file, fileName);
    return DataExportResult(
      fileName: fileName,
      shareStatus: shareResult.status,
    );
  }

  static Future<ShareResult> _shareWithPlatform(
    XFile file,
    String fileName,
  ) =>
      SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [fileName],
          title: 'Masarak data export',
          subject: 'Masarak data export',
        ),
      );

  static Map<String, dynamic> _requiredRecord(
    Map<String, dynamic> data,
    String key,
  ) {
    final value = data[key];
    if (value is! Map) {
      throw FormatException('The export data is missing the $key record.');
    }
    return Map<String, dynamic>.from(value);
  }

  static List<Map<String, dynamic>> _records(
    Map<String, dynamic> data,
    String key,
  ) {
    final value = data[key];
    if (value is! List) {
      throw FormatException('The export data is missing the $key list.');
    }
    return value.map((record) {
      if (record is! Map) {
        throw FormatException('The $key list contains an invalid record.');
      }
      return Map<String, dynamic>.from(record);
    }).toList();
  }

  static Object? _jsonValue(Object? value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    if (value is Timestamp) {
      return value.toDate().toUtc().toIso8601String();
    }
    if (value is DateTime) return value.toUtc().toIso8601String();
    if (value is Uint8List) return base64Encode(value);
    if (value is Map) {
      final result = <String, Object?>{};
      for (final entry in value.entries) {
        final key = entry.key;
        if (key is! String) {
          throw const FormatException(
            'Export data contains a non-string map key.',
          );
        }
        result[key] = _jsonValue(entry.value);
      }
      return result;
    }
    if (value is Iterable) return value.map(_jsonValue).toList();
    throw FormatException(
      'Export data contains an unsupported value: ${value.runtimeType}.',
    );
  }

  static String _safeFileName(String value) {
    final name = value.split(RegExp(r'[/\\]')).last.trim();
    if (name.isEmpty || name == '.' || name == '..') {
      throw StateError('The stored CV file name is invalid.');
    }
    return name.replaceAll(RegExp(r'[\x00-\x1f]'), '_');
  }

  static String _exportFileName(String extension) =>
      'masarak_data_export_${DateTime.now().toUtc().microsecondsSinceEpoch}.$extension';
}
