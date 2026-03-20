import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../../domain/entities/app_user.dart';

// Provider for the Auth Repository Implementation
final authRepositoryProvider = Provider<AuthRepositoryImpl>((ref) {
  return AuthRepositoryImpl();
});

// Provider for Auth Use Cases
final authUseCasesProvider = Provider<AuthUseCases>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthUseCases(repository);
});

// Stream Provider for listening to User Authentication State Changes
final authStateProvider = StreamProvider<AppUser?>((ref) {
  final authUseCases = ref.watch(authUseCasesProvider);
  return authUseCases.authStateChanges;
});
