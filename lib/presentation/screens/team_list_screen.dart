import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/team_provider.dart';
import '../providers/auth_provider.dart';
import 'create_team_screen.dart';
import 'team_dashboard_screen.dart';
import '../../core/theme/app_theme.dart';

class TeamListScreen extends ConsumerWidget {
  const TeamListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userTeamsAsync = ref.watch(userTeamsProvider);
    final user = ref.watch(authStateProvider).value;
    final isManager = user?.roles.isManager ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text('My Teams', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: userTeamsAsync.when(
        data: (teams) {
          if (teams.isEmpty) {
            return _buildEmptyState(context, isManager);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: teams.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final team = teams[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => TeamDashboardScreen(team: team)),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.primaryGreen, width: 2),
                          ),
                          child: team.logoUrl != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(team.logoUrl!, fit: BoxFit.cover),
                                )
                              : Center(
                                  child: Text(
                                    team.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.accentOrange),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(team.name, style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.sports, size: 16, color: Colors.white60),
                                  const SizedBox(width: 4),
                                  Text(team.sportType.toUpperCase(), style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w500, letterSpacing: 1.2)),
                                  const Spacer(),
                                  Text('${team.roster.length} members', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white30),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: isManager
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.accentOrange,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Create Team', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateTeamScreen()));
              },
            )
          : null,
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isManager) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shield_outlined, size: 80, color: Colors.white24),
            const SizedBox(height: 24),
            Text('No Teams Yet', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            Text(
              isManager ? 'Create your first team to get started!' : "You haven't joined any teams yet.\nAsk your team manager to invite you.",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.white60),
            ),
            if (isManager) ...[
              const SizedBox(height: 32),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Create Team'),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateTeamScreen()));
                },
              ),
            ] else ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppTheme.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppTheme.accentOrange),
                    SizedBox(width: 12),
                    Expanded(child: Text('Only Managers can create teams. You can be added to a team by your manager.', style: TextStyle(color: Colors.white70, fontSize: 13))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
