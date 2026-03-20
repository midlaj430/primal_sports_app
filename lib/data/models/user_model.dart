import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/app_user.dart';

class UserModel extends AppUser {
  const UserModel({
    required super.uid,
    super.email,
    required super.name,
    super.phone,
    super.photoUrl,
    required super.status,
    required super.fcmTokens,
    required super.roles,
    required super.sportProfiles,
    required super.createdAt,
    super.profileComplete,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return UserModel(
      uid: data['uid'] ?? '',
      email: data['email'],
      name: data['name'] ?? '',
      phone: data['phone'],
      photoUrl: data['photo_url'],
      status: data['status'] ?? 'offline',
      fcmTokens: List<String>.from(data['fcm_tokens'] ?? []),
      roles: _parseRoles(data['roles']),
      sportProfiles: _parseSportProfiles(data['sport_profiles']),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      profileComplete: data['profile_complete'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'phone': phone,
      'photo_url': photoUrl,
      'status': status,
      'fcm_tokens': fcmTokens,
      'profile_complete': profileComplete,
      'roles': {
        'is_admin': roles.isAdmin,
        'is_manager': roles.isManager,
        'is_player': roles.isPlayer,
        'is_supporter': roles.isSupporter,
      },
      'sport_profiles': {
        if (sportProfiles.football != null)
          'football': {
            'position': sportProfiles.football!.position,
            'jersey_num': sportProfiles.football!.jerseyNum,
          },
        if (sportProfiles.cricket != null)
          'cricket': {
            'batting_style': sportProfiles.cricket!.battingStyle,
            'bowling_style': sportProfiles.cricket!.bowlingStyle,
          },
        if (sportProfiles.volleyball != null)
          'volleyball': {
            'role': sportProfiles.volleyball!.role,
          },
      },
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  static AppRoles _parseRoles(Map<String, dynamic>? rolesData) {
    if (rolesData == null) return const AppRoles();
    return AppRoles(
      isAdmin: rolesData['is_admin'] ?? false,
      isManager: rolesData['is_manager'] ?? false,
      isPlayer: rolesData['is_player'] ?? false,
      isSupporter: rolesData['is_supporter'] ?? true,
    );
  }

  static SportProfiles _parseSportProfiles(Map<String, dynamic>? data) {
    if (data == null) return const SportProfiles();

    return SportProfiles(
      football: data['football'] != null
          ? FootballProfile(
              position: data['football']['position'] ?? '',
              jerseyNum: data['football']['jersey_num'] ?? 0,
            )
          : null,
      cricket: data['cricket'] != null
          ? CricketProfile(
              battingStyle: data['cricket']['batting_style'] ?? '',
              bowlingStyle: data['cricket']['bowling_style'] ?? '',
            )
          : null,
      volleyball: data['volleyball'] != null
          ? VolleyballProfile(role: data['volleyball']['role'] ?? '')
          : null,
    );
  }
}
