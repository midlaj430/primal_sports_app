import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/league.dart';
import '../../domain/entities/team.dart';
import '../providers/team_provider.dart';
import '../providers/match_provider.dart';
import '../../core/theme/app_theme.dart';
import 'package:intl/intl.dart';

class GenerateFixtureScreen extends ConsumerStatefulWidget {
  final League league;

  const GenerateFixtureScreen({super.key, required this.league});

  @override
  ConsumerState<GenerateFixtureScreen> createState() => _GenerateFixtureScreenState();
}

class _GenerateFixtureScreenState extends ConsumerState<GenerateFixtureScreen> {
  Team? _selectedTeamA;
  Team? _selectedTeamB;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 17, minute: 0);
  final _venueController = TextEditingController();
  bool _isLoading = false;

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.accentOrange,
            onPrimary: Colors.white,
            surface: AppTheme.cardBackground,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.accentOrange,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _generateFixture() async {
    if (_selectedTeamA == null || _selectedTeamB == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select both teams')));
      return;
    }
    if (_selectedTeamA!.teamId == _selectedTeamB!.teamId) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A team cannot play against itself')));
      return;
    }
    if (_venueController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a venue')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final combinedDateTime = DateTime(
        _selectedDate.year, _selectedDate.month, _selectedDate.day, _selectedTime.hour, _selectedTime.minute,
      );

      await ref.read(matchUseCasesProvider).createMatchFixture(
        leagueId: widget.league.leagueId,
        sportType: widget.league.sportType,
        dateTime: combinedDateTime,
        venue: _venueController.text.trim(),
        teamA: _selectedTeamA!,
        teamB: _selectedTeamB!,
      );

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // In a real app, we'd query teams directly from the league's 'teams' array
    // For now we'll fetch all teams the user is part of to populate the dropdowns
    final userTeamsAsync = ref.watch(userTeamsProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Schedule Match', style: GoogleFonts.outfit())),
      body: userTeamsAsync.when(
        data: (teams) {
          if (teams.length < 2) {
             return Center(child: Padding(
               padding: const EdgeInsets.all(24.0),
               child: Text('You need at least 2 teams in the system to schedule a match.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 16)),
             ));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTeamSelector('Home Team', teams, _selectedTeamA, (t) => setState(() => _selectedTeamA = t)),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(child: Text('VS', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.accentOrange))),
                ),
                _buildTeamSelector('Away Team', teams, _selectedTeamB, (t) => setState(() => _selectedTeamB = t)),
                const SizedBox(height: 32),
                
                Text('Match Details', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _selectDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Date', prefixIcon: Icon(Icons.calendar_today, color: AppTheme.accentOrange)),
                          child: Text(DateFormat('MMM dd, yyyy').format(_selectedDate), style: const TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: InkWell(
                        onTap: _selectTime,
                        child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Time', prefixIcon: Icon(Icons.access_time, color: AppTheme.accentOrange)),
                            child: Text(_selectedTime.format(context), style: const TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _venueController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Venue',
                    prefixIcon: Icon(Icons.location_on, color: AppTheme.accentOrange),
                  ),
                ),
                const SizedBox(height: 48),
                
                if (_isLoading)
                  const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange))
                else
                  ElevatedButton(
                    onPressed: _generateFixture,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentOrange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('SCHEDULE MATCH', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error loading teams: $error')),
      ),
    );
  }

  Widget _buildTeamSelector(String label, List<Team> teams, Team? selectedValue, ValueChanged<Team?> onChanged) {
    return DropdownButtonFormField<Team>(
      value: selectedValue,
      dropdownColor: AppTheme.cardBackground,
      decoration: InputDecoration(
        labelText: label,
      ),
      items: teams.map((team) {
        return DropdownMenuItem<Team>(
          value: team,
          child: Text(team.name, style: const TextStyle(color: Colors.white)),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}
