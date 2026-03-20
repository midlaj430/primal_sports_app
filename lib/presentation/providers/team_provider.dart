import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/team_repository_impl.dart';
import '../../domain/usecases/team_usecases.dart';
import '../../domain/entities/team.dart';
import 'auth_provider.dart';

// Repository Provider
final teamRepositoryProvider = Provider<TeamRepositoryImpl>((ref) {
  return TeamRepositoryImpl();
});

// Use Cases Provider
final teamUseCasesProvider = Provider<TeamUseCases>((ref) {
  final repository = ref.watch(teamRepositoryProvider);
  return TeamUseCases(repository);
});

// Stream Provider for listening to teams matching the current user
final userTeamsProvider = StreamProvider<List<Team>>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  
  if (user == null) {
    return const Stream.empty();
  }

  final useCases = ref.watch(teamUseCasesProvider);
  return useCases.getUserTeams(user.uid);
});
