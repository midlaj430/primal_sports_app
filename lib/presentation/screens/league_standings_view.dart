import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/league_provider.dart';
import '../../core/theme/app_theme.dart';

class LeagueStandingsView extends ConsumerWidget {
  final String leagueId;
  final String sportType;

  const LeagueStandingsView({super.key, required this.leagueId, required this.sportType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (sportType != 'football') {
       return Center(child: Text('Standings for $sportType coming soon!', style: const TextStyle(color: Colors.white70)));
    }

    final standingsAsync = ref.watch(leagueStandingsProvider(leagueId));

    return standingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange)),
      error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.redAccent))),
      data: (standings) {
        if (standings.isEmpty) {
          return const Center(
            child: Text('No matches played yet.\nStandings will appear here.', 
              textAlign: TextAlign.center, 
              style: TextStyle(color: Colors.white54, fontSize: 16)
            )
          );
        }

        // Sort by Points (descending), then Goal Difference (descending)
        standings.sort((a, b) {
            int cmp = (b['points'] as int).compareTo(a['points'] as int);
            if (cmp != 0) return cmp;
            return (b['goal_difference'] as int).compareTo(a['goal_difference'] as int);
        });

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
            child: DataTable(
              headingRowColor: WidgetStateProperty.resolveWith((states) => Colors.black26),
              dataRowColor: WidgetStateProperty.resolveWith((states) => AppTheme.cardBackground),
              columns: const [
                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54))),
                DataColumn(label: Text('Team', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('MP', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54)), tooltip: 'Matches Played'),
                DataColumn(label: Text('W', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54)), tooltip: 'Wins'),
                DataColumn(label: Text('D', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54)), tooltip: 'Draws'),
                DataColumn(label: Text('L', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54)), tooltip: 'Losses'),
                DataColumn(label: Text('GD', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54)), tooltip: 'Goal Difference'),
                DataColumn(label: Text('Pts', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange)), tooltip: 'Points'),
              ],
              rows: List.generate(standings.length, (index) {
                 final stat = standings[index];
                 return DataRow(
                   cells: [
                     DataCell(Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold))),
                     DataCell(Text(stat['team_name'] ?? 'Unknown', style: GoogleFonts.outfit(fontWeight: FontWeight.w600))),
                     DataCell(Text(stat['played'].toString())),
                     DataCell(Text(stat['wins'].toString())),
                     DataCell(Text(stat['draws'].toString())),
                     DataCell(Text(stat['losses'].toString())),
                     DataCell(Text(stat['goal_difference'].toString())),
                     DataCell(Text(stat['points'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange))),
                   ]
                 );
              }),
            ),
          ),
        );
      },
    );
  }
}
