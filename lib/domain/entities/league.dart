class League {
  final String leagueId;
  final String name;
  final String sportType; // 'football', 'cricket', 'volleyball'
  final String season;
  final String status; // 'upcoming', 'active', 'completed'
  final List<String> teams; // List of team IDs
  final String? rules;
  final DateTime createdAt;

  League({
    required this.leagueId,
    required this.name,
    required this.sportType,
    required this.season,
    required this.status,
    required this.teams,
    this.rules,
    required this.createdAt,
  });

  League copyWith({
    String? leagueId,
    String? name,
    String? sportType,
    String? season,
    String? status,
    List<String>? teams,
    String? rules,
    DateTime? createdAt,
  }) {
    return League(
      leagueId: leagueId ?? this.leagueId,
      name: name ?? this.name,
      sportType: sportType ?? this.sportType,
      season: season ?? this.season,
      status: status ?? this.status,
      teams: teams ?? this.teams,
      rules: rules ?? this.rules,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
