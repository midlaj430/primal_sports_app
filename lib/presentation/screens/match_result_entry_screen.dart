import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/match.dart' as entity;
import '../providers/match_provider.dart';
import '../../core/theme/app_theme.dart';

class MatchResultEntryScreen extends ConsumerStatefulWidget {
  final entity.Match match;

  const MatchResultEntryScreen({super.key, required this.match});

  @override
  ConsumerState<MatchResultEntryScreen> createState() => _MatchResultEntryScreenState();
}

class _MatchResultEntryScreenState extends ConsumerState<MatchResultEntryScreen> {
  final _teamAScoreController = TextEditingController();
  final _teamBScoreController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitResult() async {
     if (_teamAScoreController.text.trim().isEmpty || _teamBScoreController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter scores for both teams')));
        return;
     }

     final scoreA = int.tryParse(_teamAScoreController.text.trim());
     final scoreB = int.tryParse(_teamBScoreController.text.trim());

     if (scoreA == null || scoreB == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scores must be valid numbers')));
        return;
     }

     setState(() => _isLoading = true);

     try {
        final useCases = ref.read(matchUseCasesProvider);
        
        // 1. Record the score
        await useCases.recordScore(widget.match.matchId, {
           'team_a': scoreA,
           'team_b': scoreB,
        });

        // 2. Mark match as completed
        // This will trigger the Cloud Function to update the points table!
        await useCases.finishMatch(widget.match.matchId);

        if (mounted) Navigator.pop(context);
     } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving result: $e')));
     } finally {
        if (mounted) setState(() => _isLoading = false);
     }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.match.sportType != 'football') {
       return Scaffold(
          appBar: AppBar(title: const Text('Enter Result')),
          body: Center(child: Text('Result entry for ${widget.match.sportType} coming soon!', style: const TextStyle(color: Colors.white70))),
       );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Enter Match Result', style: GoogleFonts.outfit()),
      ),
      body: SingleChildScrollView(
         padding: const EdgeInsets.all(24),
         child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
               Text('Final Score', textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.accentOrange)),
               const SizedBox(height: 32),
               
               Row(
                 mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                 children: [
                    Expanded(
                      child: Column(
                        children: [
                           Text(widget.match.teamA.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                           const SizedBox(height: 16),
                           TextField(
                             controller: _teamAScoreController,
                             keyboardType: TextInputType.number,
                             textAlign: TextAlign.center,
                             style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                             decoration: InputDecoration(
                                hintText: '0',
                                filled: true,
                                fillColor: AppTheme.cardBackground,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                             ),
                           ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.0),
                      child: Text(':', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white54)),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                           Text(widget.match.teamB.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                           const SizedBox(height: 16),
                           TextField(
                             controller: _teamBScoreController,
                             keyboardType: TextInputType.number,
                             textAlign: TextAlign.center,
                             style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                             decoration: InputDecoration(
                                hintText: '0',
                                filled: true,
                                fillColor: AppTheme.cardBackground,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                             ),
                           ),
                        ],
                      ),
                    ),
                 ],
               ),
               
               const SizedBox(height: 64),
               if (_isLoading)
                 const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange))
               else
                 ElevatedButton.icon(
                   onPressed: _submitResult,
                   icon: const Icon(Icons.check_circle, color: Colors.white),
                   label: const Text('SUBMIT FINAL RESULT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                   style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentOrange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                   ),
                 )
            ],
         ),
      ),
    );
  }

  @override
  void dispose() {
     _teamAScoreController.dispose();
     _teamBScoreController.dispose();
     super.dispose();
  }
}
