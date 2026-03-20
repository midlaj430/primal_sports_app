class Match {
  final String matchId;
  final String leagueId;
  final String sportType;
  final DateTime dateTime;
  final String status; // 'scheduled', 'live', 'completed', 'cancelled'
  final String venue;
  final MatchTeam teamA;
  final MatchTeam teamB;
  final Map<String, dynamic> score; // Format changes based on sport
  final Map<String, dynamic>? cricketDetails; // Populated only for cricket

  Match({
    required this.matchId,
    required this.leagueId,
    required this.sportType,
    required this.dateTime,
    required this.status,
    required this.venue,
    required this.teamA,
    required this.teamB,
    required this.score,
    this.cricketDetails,
  });
}

class MatchTeam {
  final String id;
  final String name;
  final String? logoUrl;

  MatchTeam({
    required this.id,
    required this.name,
    this.logoUrl,
  });
}
