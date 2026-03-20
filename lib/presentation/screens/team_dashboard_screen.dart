import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/team.dart';
import '../providers/team_provider.dart';
import '../providers/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../providers/chat_provider.dart';
import '../../domain/entities/chat.dart';
import 'chat_room_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/user_model.dart';
import 'dart:async';

class TeamDashboardScreen extends ConsumerStatefulWidget {
  final Team team;

  const TeamDashboardScreen({super.key, required this.team});

  @override
  ConsumerState<TeamDashboardScreen> createState() => _TeamDashboardScreenState();
}

class _TeamDashboardScreenState extends ConsumerState<TeamDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.team.name, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            tooltip: 'Team Locker Room',
            onPressed: () async {
              try {
                // Show loading indicator
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange)),
                );

                final chatRepository = ref.read(chatRepositoryProvider);
                final chatRoomId = await chatRepository.getOrCreateTeamChatRoom(
                  widget.team.teamId,
                  widget.team.name,
                  widget.team.logoUrl,
                  widget.team.roster,
                );

                if (mounted) {
                  Navigator.pop(context); // Dismiss loading

                  // Refetch the chat room object to pass to the screen (a better way is to fetch via provider, but this works for now)
                  final room = ChatRoom(
                    id: chatRoomId,
                    type: 'team',
                    refId: widget.team.teamId,
                    name: '${widget.team.name} Locker Room',
                    photoUrl: widget.team.logoUrl,
                    participants: widget.team.roster,
                    unreadCount: {},
                    updatedAt: DateTime.now(),
                  );

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatRoomScreen(chatRoom: room),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
                }
              }
            },
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppTheme.cardBackground,
        selectedItemColor: AppTheme.accentOrange,
        unselectedItemColor: Colors.white60,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Roster'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events), label: 'Matches'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildRosterTab();
      case 1:
        return const Center(child: Text('Matches coming soon', style: TextStyle(color: Colors.white70)));
      case 2:
        return _buildSettingsTab();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildRosterTab() {
     // For now, load players directly from Firestore based on the roster array
     // In a production app, we'd use a unified provider to fetch User objects given UIDs
     return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where(FieldPath.documentId, whereIn: widget.team.roster.isNotEmpty ? widget.team.roster : ['dummy'])
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange));
          }
          if (snapshot.hasError) {
             return Center(child: Text('Error loading roster: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }

          final players = snapshot.data?.docs.map((doc) => UserModel.fromFirestore(doc)).toList() ?? [];
          final currentUserUid = ref.watch(authStateProvider).value?.uid;
          final isManager = widget.team.managerId == currentUserUid;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: players.length + (isManager ? 1 : 0), // +1 for "Add Player" button
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == players.length) {
                return _buildAddPlayerButton();
              }
              final player = players[index];
              return _buildPlayerCard(player, isManager);
            },
          );
        },
     );
  }

  Widget _buildPlayerCard(AppUser player, bool isManager) {
    final isCaptain = widget.team.captainId == player.uid;
    final isViceCaptain = widget.team.viceCaptainId == player.uid;
    final isTeamManager = widget.team.managerId == player.uid;

    String roleBadge = 'PLAYER';
    Color badgeColor = Colors.grey;
    if (isTeamManager) { roleBadge = 'MANAGER'; badgeColor = Colors.purpleAccent; }
    else if (isCaptain) { roleBadge = 'CAPTAIN'; badgeColor = AppTheme.accentOrange; }
    else if (isViceCaptain) { roleBadge = 'VICE-CAPT'; badgeColor = Colors.blueAccent; }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryGreen,
          radius: 24,
          child: Text(player.name.isNotEmpty ? player.name.substring(0, 1).toUpperCase() : '?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Text(player.name, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Row(
            children: [
               Container(
                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                 decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8), border: Border.all(color: badgeColor)),
                 child: Text(roleBadge, style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.bold)),
               ),
            ],
          ),
        ),
        trailing: isManager && !isTeamManager ? PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white70),
          color: AppTheme.cardBackground,
          onSelected: (value) => _handleRosterAction(value, player.uid),
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'make_captain', child: Text('Make Captain')),
            const PopupMenuItem(value: 'make_vice_captain', child: Text('Make Vice-Captain')),
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'remove', child: Text('Remove from Team', style: TextStyle(color: Colors.redAccent))),
          ],
        ) : null,
      ),
    );
  }

  Widget _buildAddPlayerButton() {
     return OutlinedButton.icon(
       icon: const Icon(Icons.person_add, color: AppTheme.accentOrange),
       label: const Text('Add Player to Roster', style: TextStyle(color: AppTheme.accentOrange)),
       style: OutlinedButton.styleFrom(
         padding: const EdgeInsets.symmetric(vertical: 16),
         side: const BorderSide(color: AppTheme.accentOrange, width: 2),
         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
       ),
       onPressed: () {
          _showAddPlayerDialog();
       },
     );
  }

  void _showAddPlayerDialog() {
    final uidController = TextEditingController();
    AppUser? foundUser;
    bool isSearching = false;
    String? error;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final bool isAlreadyInRoster = foundUser != null && widget.team.roster.contains(foundUser!.uid);

          return AlertDialog(
            backgroundColor: AppTheme.cardBackground,
            title: Text('Add Player to Roster', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter the Player\'s unique ID to verify and add them to the team.', 
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 16),
                TextField(
                  controller: uidController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'Player UID',
                    hintText: 'Paste UID here',
                    suffixIcon: isSearching 
                      ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentOrange)))
                      : IconButton(
                          icon: const Icon(Icons.search, color: AppTheme.accentOrange),
                          onPressed: () async {
                            final uid = uidController.text.trim();
                            if (uid.isEmpty) return;
                            
                            setDialogState(() {
                              isSearching = true;
                              error = null;
                              foundUser = null;
                            });

                            try {
                              final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
                              if (doc.exists) {
                                setDialogState(() {
                                  foundUser = UserModel.fromFirestore(doc);
                                  isSearching = false;
                                });
                              } else {
                                setDialogState(() {
                                  error = 'User not found. Check the ID.';
                                  isSearching = false;
                                });
                              }
                            } catch (e) {
                              setDialogState(() {
                                error = 'Error searching user.';
                                isSearching = false;
                              });
                            }
                          },
                        ),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                ],
                if (foundUser != null) ...[
                  const SizedBox(height: 20),
                  const Text('Verified Player:', style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isAlreadyInRoster ? Colors.orange.withValues(alpha: 0.3) : Colors.white10),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppTheme.primaryGreen,
                          backgroundImage: foundUser!.photoUrl != null ? NetworkImage(foundUser!.photoUrl!) : null,
                          child: foundUser!.photoUrl == null ? Text(foundUser!.name.substring(0, 1).toUpperCase()) : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(foundUser!.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              Text(isAlreadyInRoster ? 'Already in roster' : 'Ready to add', 
                                style: TextStyle(color: isAlreadyInRoster ? Colors.orange : Colors.white54, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
              ),
              ElevatedButton(
                onPressed: (foundUser == null || isAlreadyInRoster) ? null : () async {
                  final userToAdd = foundUser!;
                  Navigator.pop(context);
                  try {
                    await ref.read(teamUseCasesProvider).addPlayerToRoster(widget.team.teamId, userToAdd.uid);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('✅ ${userToAdd.name} added to roster!')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to add player: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentOrange,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white10,
                ),
                child: const Text('Confirm Add'),
              )
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleRosterAction(String action, String playerUid) async {
      try {
        final useCases = ref.read(teamUseCasesProvider);
        if (action == 'remove') {
          await useCases.removePlayerFromRoster(widget.team.teamId, playerUid);
        } else if (action == 'make_captain') {
           // Create updated team logic here
           final updated = Team(
              teamId: widget.team.teamId,
              name: widget.team.name,
              logoUrl: widget.team.logoUrl,
              sportType: widget.team.sportType,
              managerId: widget.team.managerId,
              captainId: playerUid,
              viceCaptainId: widget.team.viceCaptainId,
              roster: widget.team.roster,
              createdAt: widget.team.createdAt
           );
           await useCases.updateTeam(updated);
        } else if (action == 'make_vice_captain') {
           final updated = Team(
              teamId: widget.team.teamId,
              name: widget.team.name,
              logoUrl: widget.team.logoUrl,
              sportType: widget.team.sportType,
              managerId: widget.team.managerId,
              captainId: widget.team.captainId,
              viceCaptainId: playerUid,
              roster: widget.team.roster,
              createdAt: widget.team.createdAt
           );
           await useCases.updateTeam(updated);
        }
      } catch (e) {
         if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
  }

  Widget _buildSettingsTab() {
    return const Center(child: Text('Team Settings (Coming Soon)', style: TextStyle(color: Colors.white70)));
  }
}
