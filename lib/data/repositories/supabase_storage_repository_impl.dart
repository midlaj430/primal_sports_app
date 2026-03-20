import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/repositories/storage_repository.dart';

class SupabaseStorageRepositoryImpl implements StorageRepository {
  final SupabaseClient _client = Supabase.instance.client;

  @override
  Future<String> uploadFile({
    required File file,
    required String path,
    required String bucket,
  }) async {
    try {
      // 1. Upload the file
      // If file already exists, it will overwrite if upsert is true
      await _client.storage.from(bucket).upload(
            path,
            file,
            fileOptions: const FileOptions(upsert: true),
          );

      // 2. Get public URL with cache buster
      final String publicUrl = _client.storage.from(bucket).getPublicUrl(path);
      final String freshUrl = '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';

      return freshUrl;
    } catch (e) {
      throw Exception('Failed to upload file to Supabase: $e');
    }
  }

  @override
  Future<void> deleteFile({
    required String path,
    required String bucket,
  }) async {
    try {
      await _client.storage.from(bucket).remove([path]);
    } catch (e) {
      throw Exception('Failed to delete file from Supabase: $e');
    }
  }
}
