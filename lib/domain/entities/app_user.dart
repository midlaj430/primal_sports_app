class AppUser {
  final String uid;
  final String? email;
  final String name;
  final String? phone;
  final String? photoUrl;
  final String status;
  final List<String> fcmTokens;
  final AppRoles roles;
  final SportProfiles sportProfiles;
  final DateTime createdAt;
  final bool profileComplete;

  const AppUser({
    required this.uid,
    this.email,
    required this.name,
    this.phone,
    this.photoUrl,
    required this.status,
    required this.fcmTokens,
    required this.roles,
    required this.sportProfiles,
    required this.createdAt,
    this.profileComplete = false,
  });
}

class AppRoles {
  final bool isAdmin;
  final bool isManager;
  final bool isPlayer;
  final bool isSupporter;

  const AppRoles({
    this.isAdmin = false,
    this.isManager = false,
    this.isPlayer = false,
    this.isSupporter = true,
  });
}

class SportProfiles {
  final FootballProfile? football;
  final CricketProfile? cricket;
  final VolleyballProfile? volleyball;

  const SportProfiles({
    this.football,
    this.cricket,
    this.volleyball,
  });
}

class FootballProfile {
  final String position;
  final int jerseyNum;

  const FootballProfile({required this.position, required this.jerseyNum});
}

class CricketProfile {
  final String battingStyle;
  final String bowlingStyle;

  const CricketProfile({required this.battingStyle, required this.bowlingStyle});
}

class VolleyballProfile {
  final String role;

  const VolleyballProfile({required this.role});
}
