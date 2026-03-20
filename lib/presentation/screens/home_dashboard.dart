import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'team_list_screen.dart';
import 'league_list_screen.dart';
import 'chat_list_screen.dart';
import 'profile_screen.dart';

class HomeDashboard extends ConsumerWidget {
  const HomeDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBackground,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Primal Sports', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            if (user != null)
              Text('Welcome, ${user.name.split(' ').first}', style: GoogleFonts.inter(fontSize: 12, color: Colors.white54)),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.cardBackground,
                backgroundImage: user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
                child: user?.photoUrl == null ? const Icon(Icons.person, color: Colors.white54, size: 20) : null,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Role badge
              if (user != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: user.roles.isManager ? AppTheme.primaryGreen.withValues(alpha: 0.15) : user.roles.isPlayer ? AppTheme.accentOrange.withValues(alpha: 0.15) : Colors.blueAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: user.roles.isManager ? AppTheme.primaryGreen : user.roles.isPlayer ? AppTheme.accentOrange : Colors.blueAccent),
                  ),
                  child: Text(
                    user.roles.isManager ? '⚙️ Manager' : user.roles.isPlayer ? '🏅 Player' : '👥 Supporter',
                    style: TextStyle(color: user.roles.isManager ? AppTheme.primaryGreen : user.roles.isPlayer ? AppTheme.accentOrange : Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              Text('Quick Access', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _DashboardTile(
                      icon: Icons.groups,
                      label: 'My Teams',
                      color: const Color(0xFF004D40),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeamListScreen())),
                    ),
                    _DashboardTile(
                      icon: Icons.emoji_events,
                      label: 'Leagues & Tournaments',
                      color: const Color(0xFFFF7F00),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeagueListScreen())),
                    ),
                    _DashboardTile(
                      icon: Icons.chat_bubble_outline,
                      label: 'Inbox',
                      color: const Color(0xFF673AB7),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatListScreen())),
                    ),
                    _DashboardTile(
                      icon: Icons.person_outline,
                      label: 'My Profile',
                      color: const Color(0xFF1565C0),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _DashboardTile({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(height: 12),
            Text(label, textAlign: TextAlign.center, style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}


