import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/league.dart';
import '../providers/match_provider.dart';
import '../../core/theme/app_theme.dart';
import 'generate_fixture_screen.dart';
import 'match_result_entry_screen.dart';
import 'league_standings_view.dart';
import 'package:intl/intl.dart';

class LeagueDashboardScreen extends ConsumerStatefulWidget {
  final League league;

  const LeagueDashboardScreen({super.key, required this.league});

  @override
  ConsumerState<LeagueDashboardScreen> createState() => _LeagueDashboardScreenState();
}

class _LeagueDashboardScreenState extends ConsumerState<LeagueDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.league.name, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppTheme.cardBackground,
        selectedItemColor: AppTheme.accentOrange,
        unselectedItemColor: Colors.white60,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.format_list_numbered), label: 'Standings'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: 'Fixtures'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return LeagueStandingsView(leagueId: widget.league.leagueId, sportType: widget.league.sportType);
      case 1:
        return _buildFixturesTab();
      case 2:
        return const Center(child: Text('League Settings', style: TextStyle(color: Colors.white70)));
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildFixturesTab() {
    final fixturesAsync = ref.watch(leagueFixturesProvider(widget.league.leagueId));

    return Scaffold(
       backgroundColor: Colors.transparent,
       body: fixturesAsync.when(
          data: (matches) {
            if (matches.isEmpty) {
               return _buildEmptyFixturesState();
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: matches.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final match = matches[index];
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (match.status != 'completed') {
                         Navigator.push(context, MaterialPageRoute(builder: (context) => MatchResultEntryScreen(match: match)));
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                               Text(DateFormat('MMM dd • h:mm a').format(match.dateTime), style: const TextStyle(color: Colors.white60, fontSize: 12)),
                               _buildMatchStatusBadge(match.status),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                               Expanded(child: Text(match.teamA.name, textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600))),
                               const Padding(
                                 padding: EdgeInsets.symmetric(horizontal: 16.0),
                                 child: Text('VS', style: TextStyle(color: AppTheme.accentOrange, fontWeight: FontWeight.bold)),
                               ),
                               Expanded(child: Text(match.teamB.name, textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600))),
                            ],
                          ),
                          if (match.status == 'completed' && match.sportType == 'football') ...[
                             const SizedBox(height: 12),
                             Text('${match.score["team_a"]} - ${match.score["team_b"]}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                          ],
                          const SizedBox(height: 12),
                          const Divider(color: Colors.white12),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.location_on, size: 14, color: Colors.white54),
                              const SizedBox(width: 4),
                              Text(match.venue, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Error: $error')),
       ),
       floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppTheme.accentOrange,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Add Fixture', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          onPressed: () {
             Navigator.push(context, MaterialPageRoute(builder: (context) => GenerateFixtureScreen(league: widget.league)));
          },
       ),
    );
  }


  Widget _buildMatchStatusBadge(String status) {
     Color color = Colors.grey;
     if (status == 'live') color = Colors.redAccent;
     if (status == 'completed') color = Colors.greenAccent;
     if (status == 'scheduled') color = Colors.blueAccent;

     return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4), border: Border.all(color: color)),
        child: Text(status.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
     );
  }

  Widget _buildEmptyFixturesState() {
     return Center(
       child: Column(
         mainAxisAlignment: MainAxisAlignment.center,
         children: [
            const Icon(Icons.calendar_today, size: 80, color: Colors.white24),
            const SizedBox(height: 16),
            Text('No Fixtures Scheduled', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            const Text('Generate your first match fixture\nto get the league started.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
         ],
       ),
     );
  }
}
