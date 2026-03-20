import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/league.dart';
import '../../domain/repositories/league_repository.dart';
import '../models/league_model.dart';
import 'package:uuid/uuid.dart';

class LeagueRepositoryImpl implements LeagueRepository {
  final FirebaseFirestore _firestore;

  LeagueRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<League> createLeague({
    required String name,
    required String sportType,
    required String season,
    String? rules,
  }) async {
    final leagueId = const Uuid().v4();
    
    final newLeague = LeagueModel(
      leagueId: leagueId,
      name: name,
      sportType: sportType,
      season: season,
      status: 'upcoming',
      teams: [],
      rules: rules,
      createdAt: DateTime.now(),
    );

    await _firestore.collection('leagues').doc(leagueId).set(newLeague.toFirestore());
    return newLeague;
  }

  @override
  Future<League?> getLeagueById(String leagueId) async {
    final doc = await _firestore.collection('leagues').doc(leagueId).get();
    if (doc.exists) {
      return LeagueModel.fromFirestore(doc);
    }
    return null;
  }

  @override
  Stream<List<League>> getAllLeagues() {
    return _firestore
        .collection('leagues')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => LeagueModel.fromFirestore(doc)).toList();
    });
  }

  @override
  Future<void> updateLeague(League league) async {
    final leagueModel = LeagueModel(
      leagueId: league.leagueId,
      name: league.name,
      sportType: league.sportType,
      season: league.season,
      status: league.status,
      teams: league.teams,
      rules: league.rules,
      createdAt: league.createdAt,
    );
    await _firestore.collection('leagues').doc(league.leagueId).update(leagueModel.toFirestore());
  }

  @override
  Future<void> addTeamToLeague(String leagueId, String teamId) async {
    await _firestore.collection('leagues').doc(leagueId).update({
      'teams': FieldValue.arrayUnion([teamId])
    });
  }

  @override
  Stream<List<Map<String, dynamic>>> getLeagueStandings(String leagueId) {
    return _firestore
        .collection('leagues')
        .doc(leagueId)
        .collection('standings')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}
