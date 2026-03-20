import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/match.dart' as entity;
import '../../domain/entities/team.dart';
import '../../domain/repositories/match_repository.dart';
import '../models/match_model.dart';

class MatchRepositoryImpl implements MatchRepository {
  final FirebaseFirestore _firestore;

  MatchRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<entity.Match> createMatch({
    required String leagueId,
    required String sportType,
    required DateTime dateTime,
    required String venue,
    required Team teamA,
    required Team teamB,
  }) async {
    final matchId = const Uuid().v4();
    
    // Initialize empty scores based on sport
    Map<String, dynamic> initialScore = {};
    Map<String, dynamic>? initialCricketDetails;
    
    if (sportType == 'football') {
      initialScore = {'team_a': 0, 'team_b': 0};
    } else if (sportType == 'cricket') {
      initialCricketDetails = {
        'team_a_runs': 0, 'team_a_wickets': 0, 'team_a_overs': 0.0,
        'team_b_runs': 0, 'team_b_wickets': 0, 'team_b_overs': 0.0,
      };
    } else if (sportType == 'volleyball') {
       initialScore = {'team_a': 0, 'team_b': 0, 'sets': {}}; // Example format
    }

    final newMatch = MatchModel(
      matchId: matchId,
      leagueId: leagueId,
      sportType: sportType,
      dateTime: dateTime,
      status: 'scheduled',
      venue: venue,
      teamA: entity.MatchTeam(id: teamA.teamId, name: teamA.name, logoUrl: teamA.logoUrl),
      teamB: entity.MatchTeam(id: teamB.teamId, name: teamB.name, logoUrl: teamB.logoUrl),
      score: initialScore,
      cricketDetails: initialCricketDetails,
    );

    await _firestore.collection('matches').doc(matchId).set(newMatch.toFirestore());
    return newMatch;
  }

  @override
  Future<void> updateMatchStatus(String matchId, String status) async {
     await _firestore.collection('matches').doc(matchId).update({'status': status});
  }

  @override
  Future<void> updateMatchScore(String matchId, Map<String, dynamic> score, {Map<String, dynamic>? cricketDetails}) async {
    final updates = <String, dynamic>{'score': score};
    if (cricketDetails != null) {
      updates['cricket_details'] = cricketDetails;
    }
    await _firestore.collection('matches').doc(matchId).update(updates);
  }

  @override
  Stream<List<entity.Match>> getLeagueMatches(String leagueId) {
    return _firestore
        .collection('matches')
        .where('league_id', isEqualTo: leagueId)
        .orderBy('date_time', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => MatchModel.fromFirestore(doc)).toList();
    });
  }

  @override
  Stream<List<entity.Match>> getUpcomingMatches() {
     return _firestore
        .collection('matches')
        .where('status', isEqualTo: 'scheduled')
        .orderBy('date_time', descending: false)
        .limit(10) // Limit to next 10 upcoming matches globally
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => MatchModel.fromFirestore(doc)).toList());
  }
}
