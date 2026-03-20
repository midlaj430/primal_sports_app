import '../entities/match.dart' as entity;
import '../entities/team.dart';

abstract class MatchRepository {
  Future<entity.Match> createMatch({
    required String leagueId,
    required String sportType,
    required DateTime dateTime,
    required String venue,
    required Team teamA,
    required Team teamB,
  });

  Future<void> updateMatchStatus(String matchId, String status);
  Future<void> updateMatchScore(String matchId, Map<String, dynamic> score, {Map<String, dynamic>? cricketDetails});
  
  Stream<List<entity.Match>> getLeagueMatches(String leagueId);
  Stream<List<entity.Match>> getUpcomingMatches();
}
