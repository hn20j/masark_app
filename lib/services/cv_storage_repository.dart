import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

abstract interface class CvStorageRepository {
  Future<String> upload({
    required String uid,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  });

  Future<Uint8List> download({
    required String uid,
    required String storagePath,
  });
}

class FirebaseCvStorageRepository implements CvStorageRepository {
  FirebaseCvStorageRepository() : _storage = FirebaseStorage.instance;

  final FirebaseStorage _storage;

  static CvStorageRepository createDefault() => Firebase.apps.isEmpty
      ? const UnavailableCvStorageRepository()
      : FirebaseCvStorageRepository();

  @override
  Future<String> upload({
    required String uid,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        'users/$uid/cv/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _storage.ref(path).putData(
          bytes,
          SettableMetadata(
            contentType: contentType,
            customMetadata: {'originalFileName': fileName},
          ),
        );
    return path;
  }

  @override
  Future<Uint8List> download({
    required String uid,
    required String storagePath,
  }) async {
    final prefix = 'users/$uid/cv/';
    final fileName =
        storagePath.startsWith(prefix) ? storagePath.substring(prefix.length) : '';
    if (fileName.isEmpty || fileName.contains('/') || fileName == '..') {
      throw StateError('The CV storage path does not belong to this account.');
    }

    final bytes = await _storage.ref(storagePath).getData(5 * 1024 * 1024);
    if (bytes == null || bytes.isEmpty) {
      throw StateError('The stored CV file is empty or could not be read.');
    }
    return bytes;
  }
}

class UnavailableCvStorageRepository implements CvStorageRepository {
  const UnavailableCvStorageRepository();

  @override
  Future<String> upload({
    required String uid,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) =>
      Future.error(
        StateError('Firebase Storage is not configured for this app.'),
      );

  @override
  Future<Uint8List> download({
    required String uid,
    required String storagePath,
  }) =>
      Future.error(
        StateError('Firebase Storage is not configured for this app.'),
      );
}
