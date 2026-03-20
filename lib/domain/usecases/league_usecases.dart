import '../../domain/entities/league.dart';
import '../../domain/repositories/league_repository.dart';

class LeagueUseCases {
  final LeagueRepository repository;

  LeagueUseCases(this.repository);

  Future<League> createLeague({
    required String name,
    required String sportType,
    required String season,
    String? rules,
  }) {
    return repository.createLeague(
      name: name,
      sportType: sportType,
      season: season,
      rules: rules,
    );
  }

  Future<League?> getLeagueDetails(String leagueId) {
    return repository.getLeagueById(leagueId);
  }

  Stream<List<League>> getActiveLeagues() {
    return repository.getAllLeagues();
  }

  Future<void> enrollTeamInLeague(String leagueId, String teamId) {
    return repository.addTeamToLeague(leagueId, teamId);
  }

  Stream<List<Map<String, dynamic>>> getLeagueStandings(String leagueId) {
    return repository.getLeagueStandings(leagueId);
  }
}
