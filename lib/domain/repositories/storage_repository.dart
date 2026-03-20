import 'dart:io';

abstract class StorageRepository {
  /// Uploads a file to the storage and returns the public URL.
  /// [path] is the destination path in the bucket (e.g. 'users/uid/avatar.jpg').
  Future<String> uploadFile({
    required File file,
    required String path,
    required String bucket,
  });

  /// Deletes a file from the storage.
  Future<void> deleteFile({
    required String path,
    required String bucket,
  });
}
