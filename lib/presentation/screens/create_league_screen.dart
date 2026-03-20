import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/league_provider.dart';
import '../../core/theme/app_theme.dart';

class CreateLeagueScreen extends ConsumerStatefulWidget {
  const CreateLeagueScreen({super.key});

  @override
  ConsumerState<CreateLeagueScreen> createState() => _CreateLeagueScreenState();
}

class _CreateLeagueScreenState extends ConsumerState<CreateLeagueScreen> {
  final _nameController = TextEditingController();
  final _seasonController = TextEditingController(text: DateTime.now().year.toString());
  String _selectedSport = 'football';
  bool _isLoading = false;

  Future<void> _createLeague() async {
    if (_nameController.text.trim().isEmpty || _seasonController.text.trim().isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await ref.read(leagueUseCasesProvider).createLeague(
        name: _nameController.text.trim(),
        sportType: _selectedSport,
        season: _seasonController.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create league: $e', style: const TextStyle(color: Colors.white))),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Create a Tournament', style: GoogleFonts.outfit()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('League Details', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(
                labelText: 'League/Tournament Name',
                prefixIcon: Icon(Icons.emoji_events, color: AppTheme.accentOrange),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _seasonController,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(
                labelText: 'Season / Year',
                prefixIcon: Icon(Icons.calendar_today, color: AppTheme.accentOrange),
              ),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              initialValue: _selectedSport,
              dropdownColor: AppTheme.cardBackground,
              decoration: const InputDecoration(
                labelText: 'Primary Sport',
                prefixIcon: Icon(Icons.sports_score, color: AppTheme.accentOrange),
              ),
              items: const [
                DropdownMenuItem(value: 'football', child: Text('Football')),
                DropdownMenuItem(value: 'cricket', child: Text('Cricket')),
                DropdownMenuItem(value: 'volleyball', child: Text('Volleyball')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _selectedSport = value);
              },
            ),
            const SizedBox(height: 48),
            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange))
            else
              ElevatedButton(
                onPressed: _createLeague,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('CREATE LEAGUE', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _seasonController.dispose();
    super.dispose();
  }
}
