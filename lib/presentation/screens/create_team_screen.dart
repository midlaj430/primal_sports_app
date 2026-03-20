import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import '../providers/team_provider.dart';
import '../providers/storage_provider.dart';
import '../../core/theme/app_theme.dart';

class CreateTeamScreen extends ConsumerStatefulWidget {
  const CreateTeamScreen({super.key});

  @override
  ConsumerState<CreateTeamScreen> createState() => _CreateTeamScreenState();
}

class _CreateTeamScreenState extends ConsumerState<CreateTeamScreen> {
  final _nameController = TextEditingController();
  String _selectedSport = 'football';
  bool _isLoading = false;
  File? _logoFile;
  final _picker = ImagePicker();

  Future<void> _pickLogo() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() => _logoFile = File(image.path));
    }
  }

  Future<String?> _uploadLogo(String teamId) async {
    if (_logoFile == null) return null;
    
    final storageRepo = ref.read(storageRepositoryProvider);
    return await storageRepo.uploadFile(
      file: _logoFile!,
      path: 'teams/$teamId/logo.jpg',
      bucket: 'primal_assets',
    );
  }

  Future<void> _createTeam() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a team name')),
      );
      return;
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // Create team first (gets auto-generated ID from repo)
      final team = await ref.read(teamUseCasesProvider).createTeam(
        name: _nameController.text.trim(),
        sportType: _selectedSport,
        managerId: user.uid,
        roster: [user.uid],
      );

      // Now upload logo using the created team ID, then update team
      if (_logoFile != null) {
        final logoUrl = await _uploadLogo(team.teamId);
        if (logoUrl != null) {
          final updatedTeam = team.copyWith(logoUrl: logoUrl);
          await ref.read(teamUseCasesProvider).updateTeam(updatedTeam);
        }
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create team: $e', style: const TextStyle(color: Colors.white))),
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
        title: Text('Create a New Team', style: GoogleFonts.outfit()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo picker
            Center(
              child: GestureDetector(
                onTap: _pickLogo,
                child: Stack(
                  children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBackground,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.primaryGreen, width: 2),
                      ),
                      child: _logoFile != null
                          ? ClipOval(child: Image.file(_logoFile!, fit: BoxFit.cover))
                          : const Icon(Icons.shield, size: 48, color: Colors.white24),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: AppTheme.accentOrange, shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(child: Text(_logoFile != null ? 'Tap to change logo' : 'Tap to add team logo', style: GoogleFonts.inter(color: Colors.white54, fontSize: 13))),
            const SizedBox(height: 32),
            Text('Team Details', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(
                labelText: 'Team Name',
                prefixIcon: Icon(Icons.shield, color: AppTheme.accentOrange),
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
                onPressed: _createTeam,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('CREATE TEAM', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.5)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
