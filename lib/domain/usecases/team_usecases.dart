import '../entities/team.dart';
import '../repositories/team_repository.dart';

class TeamUseCases {
  final TeamRepository _repository;

  TeamUseCases(this._repository);

  Future<Team> createTeam({
    required String name,
    String? logoUrl,
    required String sportType,
    required String managerId,
    String? captainId,
    String? viceCaptainId,
    required List<String> roster,
  }) {
    // Ensuring the manager is always in the roster
    final completeRoster = {...roster, managerId};
    if (captainId != null) completeRoster.add(captainId);
    if (viceCaptainId != null) completeRoster.add(viceCaptainId);

    return _repository.createTeam(
      name: name,
      logoUrl: logoUrl,
      sportType: sportType,
      managerId: managerId,
      captainId: captainId,
      viceCaptainId: viceCaptainId,
      roster: completeRoster.toList(),
    );
  }

  Future<Team?> getTeamById(String teamId) {
    return _repository.getTeamById(teamId);
  }

  Stream<List<Team>> getUserTeams(String userId) {
    return _repository.getUserTeams(userId);
  }

  Future<void> updateTeam(Team team) {
    return _repository.updateTeam(team);
  }

  Future<void> addPlayerToRoster(String teamId, String playerId) {
    return _repository.addPlayerToRoster(teamId, playerId);
  }

  Future<void> removePlayerFromRoster(String teamId, String playerId) {
    return _repository.removePlayerFromRoster(teamId, playerId);
  }
}
