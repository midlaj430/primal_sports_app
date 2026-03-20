import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/team.dart';

class TeamModel extends Team {
  const TeamModel({
    required super.teamId,
    required super.name,
    super.logoUrl,
    required super.sportType,
    required super.managerId,
    super.captainId,
    super.viceCaptainId,
    required super.roster,
    required super.createdAt,
  });

  factory TeamModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return TeamModel(
      teamId: data['team_id'] ?? doc.id,
      name: data['name'] ?? '',
      logoUrl: data['logo_url'],
      sportType: data['sport_type'] ?? 'football',
      managerId: data['manager_id'] ?? '',
      captainId: data['captain_id'],
      viceCaptainId: data['vice_captain_id'],
      roster: List<String>.from(data['roster'] ?? []),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'team_id': teamId,
      'name': name,
      'logo_url': logoUrl,
      'sport_type': sportType,
      'manager_id': managerId,
      'captain_id': captainId,
      'vice_captain_id': viceCaptainId,
      'roster': roster,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}
