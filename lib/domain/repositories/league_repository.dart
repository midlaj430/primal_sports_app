import '../entities/league.dart';

abstract class LeagueRepository {
  Future<League> createLeague({
    required String name,
    required String sportType,
    required String season,
    String? rules,
  });

  Future<League?> getLeagueById(String leagueId);
  Stream<List<League>> getAllLeagues();
  Future<void> updateLeague(League league);
  Future<void> addTeamToLeague(String leagueId, String teamId);
  Stream<List<Map<String, dynamic>>> getLeagueStandings(String leagueId);
}
