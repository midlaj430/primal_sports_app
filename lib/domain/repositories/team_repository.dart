import '../entities/team.dart';

abstract class TeamRepository {
  /// Create a new team
  Future<Team> createTeam({
    required String name,
    String? logoUrl,
    required String sportType,
    required String managerId,
    String? captainId,
    String? viceCaptainId,
    required List<String> roster,
  });

  /// Get a specific team by ID
  Future<Team?> getTeamById(String teamId);

  /// Get all teams for a specific user (manager, captain, or player)
  Stream<List<Team>> getUserTeams(String userId);

  /// Update team details
  Future<void> updateTeam(Team team);

  /// Add a player to the roster
  Future<void> addPlayerToRoster(String teamId, String playerId);

  /// Remove a player from the roster
  Future<void> removePlayerFromRoster(String teamId, String playerId);
}
