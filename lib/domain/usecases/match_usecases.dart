import '../../domain/entities/match.dart' as entity;
import '../../domain/entities/team.dart';
import '../../domain/repositories/match_repository.dart';

class MatchUseCases {
  final MatchRepository repository;

  MatchUseCases(this.repository);

  Future<entity.Match> createMatchFixture({
    required String leagueId,
    required String sportType,
    required DateTime dateTime,
    required String venue,
    required Team teamA,
    required Team teamB,
  }) {
    return repository.createMatch(
      leagueId: leagueId,
      sportType: sportType,
      dateTime: dateTime,
      venue: venue,
      teamA: teamA,
      teamB: teamB,
    );
  }

  Future<void> startMatch(String matchId) {
    return repository.updateMatchStatus(matchId, 'live');
  }

  Future<void> finishMatch(String matchId) {
    return repository.updateMatchStatus(matchId, 'completed');
  }

  Future<void> recordScore(String matchId, Map<String, dynamic> score, {Map<String, dynamic>? cricketDetails}) {
    return repository.updateMatchScore(matchId, score, cricketDetails: cricketDetails);
  }

  Stream<List<entity.Match>> getLeagueFixtures(String leagueId) {
    return repository.getLeagueMatches(leagueId);
  }

  Stream<List<entity.Match>> getGlobalUpcomingMatches() {
    return repository.getUpcomingMatches();
  }
}
