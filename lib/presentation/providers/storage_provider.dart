import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/supabase_storage_repository_impl.dart';
import '../../domain/repositories/storage_repository.dart';

final storageRepositoryProvider = Provider<StorageRepository>((ref) {
  return SupabaseStorageRepositoryImpl();
});
