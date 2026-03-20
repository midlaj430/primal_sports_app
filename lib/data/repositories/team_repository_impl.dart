import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/team.dart';
import '../../domain/repositories/team_repository.dart';
import '../models/team_model.dart';
import 'package:uuid/uuid.dart';

class TeamRepositoryImpl implements TeamRepository {
  final FirebaseFirestore _firestore;

  TeamRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<Team> createTeam({
    required String name,
    String? logoUrl,
    required String sportType,
    required String managerId,
    String? captainId,
    String? viceCaptainId,
    required List<String> roster,
  }) async {
    final teamId = const Uuid().v4();
    
    final newTeam = TeamModel(
      teamId: teamId,
      name: name,
      logoUrl: logoUrl,
      sportType: sportType,
      managerId: managerId,
      captainId: captainId,
      viceCaptainId: viceCaptainId,
      roster: roster,
      createdAt: DateTime.now(),
    );

    await _firestore.collection('teams').doc(teamId).set(newTeam.toFirestore());
    return newTeam;
  }

  @override
  Future<Team?> getTeamById(String teamId) async {
    final doc = await _firestore.collection('teams').doc(teamId).get();
    if (doc.exists) {
      return TeamModel.fromFirestore(doc);
    }
    return null;
  }

  @override
  Stream<List<Team>> getUserTeams(String userId) {
    return _firestore
        .collection('teams')
        .where('roster', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => TeamModel.fromFirestore(doc)).toList();
    });
  }

  @override
  Future<void> updateTeam(Team team) async {
    final teamModel = TeamModel(
      teamId: team.teamId,
      name: team.name,
      logoUrl: team.logoUrl,
      sportType: team.sportType,
      managerId: team.managerId,
      captainId: team.captainId,
      viceCaptainId: team.viceCaptainId,
      roster: team.roster,
      createdAt: team.createdAt,
    );
    await _firestore.collection('teams').doc(team.teamId).update(teamModel.toFirestore());
  }

  @override
  Future<void> addPlayerToRoster(String teamId, String playerId) async {
    await _firestore.collection('teams').doc(teamId).update({
      'roster': FieldValue.arrayUnion([playerId])
    });
  }

  @override
  Future<void> removePlayerFromRoster(String teamId, String playerId) async {
    await _firestore.collection('teams').doc(teamId).update({
      'roster': FieldValue.arrayRemove([playerId])
    });
  }
}
