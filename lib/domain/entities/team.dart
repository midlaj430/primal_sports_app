class Team {
  final String teamId;
  final String name;
  final String? logoUrl;
  final String sportType;
  final String managerId;
  final String? captainId;
  final String? viceCaptainId;
  final List<String> roster;
  final DateTime createdAt;

  const Team({
    required this.teamId,
    required this.name,
    this.logoUrl,
    required this.sportType,
    required this.managerId,
    this.captainId,
    this.viceCaptainId,
    required this.roster,
    required this.createdAt,
  });

  Team copyWith({
    String? teamId,
    String? name,
    String? logoUrl,
    String? sportType,
    String? managerId,
    String? captainId,
    String? viceCaptainId,
    List<String>? roster,
    DateTime? createdAt,
  }) {
    return Team(
      teamId: teamId ?? this.teamId,
      name: name ?? this.name,
      logoUrl: logoUrl ?? this.logoUrl,
      sportType: sportType ?? this.sportType,
      managerId: managerId ?? this.managerId,
      captainId: captainId ?? this.captainId,
      viceCaptainId: viceCaptainId ?? this.viceCaptainId,
      roster: roster ?? this.roster,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
