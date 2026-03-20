import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/league_repository_impl.dart';
import '../../domain/usecases/league_usecases.dart';
import '../../domain/entities/league.dart';

// Repository Provider
final leagueRepositoryProvider = Provider<LeagueRepositoryImpl>((ref) {
  return LeagueRepositoryImpl();
});

// Use Cases Provider
final leagueUseCasesProvider = Provider<LeagueUseCases>((ref) {
  final repository = ref.watch(leagueRepositoryProvider);
  return LeagueUseCases(repository);
});

// Stream Provider for all leagues
final allLeaguesProvider = StreamProvider<List<League>>((ref) {
  final useCases = ref.watch(leagueUseCasesProvider);
  return useCases.getActiveLeagues();
});

// Stream Provider for league standings
final leagueStandingsProvider = StreamProvider.family<List<Map<String, dynamic>>, String>((ref, leagueId) {
  final useCases = ref.watch(leagueUseCasesProvider);
  return useCases.getLeagueStandings(leagueId);
});
