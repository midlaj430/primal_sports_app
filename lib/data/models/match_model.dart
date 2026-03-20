import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/match.dart' as entity;

class MatchModel extends entity.Match {
  MatchModel({
    required super.matchId,
    required super.leagueId,
    required super.sportType,
    required super.dateTime,
    required super.status,
    required super.venue,
    required super.teamA,
    required super.teamB,
    required super.score,
    super.cricketDetails,
  });

  factory MatchModel.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    
    return MatchModel(
      matchId: doc.id,
      leagueId: data['league_id'] ?? '',
      sportType: data['sport_type'] ?? '',
      dateTime: (data['date_time'] as Timestamp).toDate(),
      status: data['status'] ?? 'scheduled',
      venue: data['venue'] ?? '',
      teamA: entity.MatchTeam(
        id: data['team_a']['id'] ?? '',
        name: data['team_a']['name'] ?? '',
        logoUrl: data['team_a']['logo_url'],
      ),
      teamB: entity.MatchTeam(
        id: data['team_b']['id'] ?? '',
        name: data['team_b']['name'] ?? '',
        logoUrl: data['team_b']['logo_url'],
      ),
      score: Map<String, dynamic>.from(data['score'] ?? {}),
      cricketDetails: data['cricket_details'] != null ? Map<String, dynamic>.from(data['cricket_details']) : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'league_id': leagueId,
      'sport_type': sportType,
      'date_time': Timestamp.fromDate(dateTime),
      'status': status,
      'venue': venue,
      'team_a': {
        'id': teamA.id,
        'name': teamA.name,
        'logo_url': teamA.logoUrl,
      },
      'team_b': {
        'id': teamB.id,
        'name': teamB.name,
        'logo_url': teamB.logoUrl,
      },
      'score': score,
      if (cricketDetails != null) 'cricket_details': cricketDetails,
    };
  }
}
