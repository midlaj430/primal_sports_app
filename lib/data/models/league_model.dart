import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/league.dart';

class LeagueModel extends League {
  LeagueModel({
    required super.leagueId,
    required super.name,
    required super.sportType,
    required super.season,
    required super.status,
    required super.teams,
    super.rules,
    required super.createdAt,
  });

  factory LeagueModel.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return LeagueModel(
      leagueId: doc.id,
      name: data['name'] ?? '',
      sportType: data['sport_type'] ?? '',
      season: data['season'] ?? '',
      status: data['status'] ?? 'upcoming',
      teams: List<String>.from(data['teams'] ?? []),
      rules: data['rules'],
      createdAt: (data['created_at'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'sport_type': sportType,
      'season': season,
      'status': status,
      'teams': teams,
      'rules': rules,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}
