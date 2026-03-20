import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/match_repository_impl.dart';
import '../../domain/usecases/match_usecases.dart';
import '../../domain/entities/match.dart' as entity;

// Repository Provider
final matchRepositoryProvider = Provider<MatchRepositoryImpl>((ref) {
  return MatchRepositoryImpl();
});

// Use Cases Provider
final matchUseCasesProvider = Provider<MatchUseCases>((ref) {
  final repository = ref.watch(matchRepositoryProvider);
  return MatchUseCases(repository);
});

// Stream Provider for league specific fixtures
final leagueFixturesProvider = StreamProvider.family<List<entity.Match>, String>((ref, leagueId) {
  final useCases = ref.watch(matchUseCasesProvider);
  return useCases.getLeagueFixtures(leagueId);
});

// Stream Provider for global upcoming matches
final upcomingGlobalMatchesProvider = StreamProvider<List<entity.Match>>((ref) {
   final useCases = ref.watch(matchUseCasesProvider);
   return useCases.getGlobalUpcomingMatches();
});
