import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/app_user.dart';
import '../providers/auth_provider.dart';
import '../providers/storage_provider.dart';
import 'home_dashboard.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _nameController = TextEditingController();
  String _selectedRole = 'player'; // manager | player | supporter
  final Set<String> _selectedSports = {};
  File? _avatarFile;
  bool _isLoading = false;

  // Football profile
  String _footballPosition = 'Midfielder';
  String _footballJersey = '';

  // Cricket profile
  String _battingStyle = 'Right-Hand';
  String _bowlingStyle = 'Fast';

  // Volleyball profile
  String _volleyballRole = 'Outside Hitter';

  final _picker = ImagePicker();

  Future<void> _pickAvatar() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() => _avatarFile = File(image.path));
    }
  }

  Future<String?> _uploadAvatar(String uid) async {
    if (_avatarFile == null) return null;
    
    final storageRepo = ref.read(storageRepositoryProvider);
    return await storageRepo.uploadFile(
      file: _avatarFile!,
      path: 'users/$uid/avatar.jpg',
      bucket: 'primal_assets',
    );
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    if (_selectedRole == 'player' && _selectedSports.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one sport')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final firebaseUser = ref.read(authStateProvider).value;
      if (firebaseUser == null) return;
      final uid = firebaseUser.uid;

      // Upload avatar if picked
      final photoUrl = await _uploadAvatar(uid) ?? firebaseUser.photoUrl;

      // Build sport profiles
      FootballProfile? footballProfile;
      CricketProfile? cricketProfile;
      VolleyballProfile? volleyballProfile;

      if (_selectedSports.contains('football') && _selectedRole == 'player') {
        footballProfile = FootballProfile(
          position: _footballPosition,
          jerseyNum: int.tryParse(_footballJersey) ?? 0,
        );
      }
      if (_selectedSports.contains('cricket') && _selectedRole == 'player') {
        cricketProfile = CricketProfile(
          battingStyle: _battingStyle,
          bowlingStyle: _bowlingStyle,
        );
      }
      if (_selectedSports.contains('volleyball') && _selectedRole == 'player') {
        volleyballProfile = VolleyballProfile(role: _volleyballRole);
      }

      final updatedUser = UserModel(
        uid: uid,
        email: firebaseUser.email,
        name: _nameController.text.trim(),
        photoUrl: photoUrl,
        status: 'online',
        fcmTokens: firebaseUser.fcmTokens,
        profileComplete: true,
        createdAt: firebaseUser.createdAt,
        roles: AppRoles(
          isManager: _selectedRole == 'manager',
          isPlayer: _selectedRole == 'player',
          isSupporter: _selectedRole == 'supporter',
        ),
        sportProfiles: SportProfiles(
          football: footballProfile,
          cricket: cricketProfile,
          volleyball: volleyballProfile,
        ),
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(updatedUser.toFirestore());

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeDashboard()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).value;
      if (user != null && user.name.isNotEmpty) {
        _nameController.text = user.name;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    Text('Complete Your Profile', style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('Tell us about yourself to get started', style: GoogleFonts.inter(fontSize: 14, color: Colors.white54)),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Avatar picker
              Center(
                child: GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 56,
                        backgroundColor: AppTheme.cardBackground,
                        backgroundImage: _avatarFile != null ? FileImage(_avatarFile!) : null,
                        child: _avatarFile == null
                            ? Consumer(builder: (ctx, r, _) {
                                final user = r.watch(authStateProvider).value;
                                if (user?.photoUrl != null) {
                                  return ClipOval(child: Image.network(user!.photoUrl!, fit: BoxFit.cover, width: 112, height: 112));
                                }
                                return const Icon(Icons.person, size: 56, color: Colors.white38);
                              })
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: AppTheme.accentOrange, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Name
              TextField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline, color: AppTheme.accentOrange),
                ),
              ),
              const SizedBox(height: 28),

              // Role selection
              Text('I am a...', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _RoleCard(label: 'Manager', icon: Icons.manage_accounts, value: 'manager', selected: _selectedRole == 'manager', onTap: () => setState(() => _selectedRole = 'manager')),
                  const SizedBox(width: 10),
                  _RoleCard(label: 'Player', icon: Icons.sports, value: 'player', selected: _selectedRole == 'player', onTap: () => setState(() => _selectedRole = 'player')),
                  const SizedBox(width: 10),
                  _RoleCard(label: 'Supporter', icon: Icons.favorite, value: 'supporter', selected: _selectedRole == 'supporter', onTap: () => setState(() => _selectedRole = 'supporter')),
                ],
              ),

              // Sports selection (players only)
              if (_selectedRole == 'player') ...[
                const SizedBox(height: 28),
                Text('Sports I play', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    _SportChip(label: 'Football', value: 'football', icon: Icons.sports_soccer, selected: _selectedSports.contains('football'), onTap: () => setState(() => _selectedSports.contains('football') ? _selectedSports.remove('football') : _selectedSports.add('football'))),
                    _SportChip(label: 'Cricket', value: 'cricket', icon: Icons.sports_cricket, selected: _selectedSports.contains('cricket'), onTap: () => setState(() => _selectedSports.contains('cricket') ? _selectedSports.remove('cricket') : _selectedSports.add('cricket'))),
                    _SportChip(label: 'Volleyball', value: 'volleyball', icon: Icons.sports_volleyball, selected: _selectedSports.contains('volleyball'), onTap: () => setState(() => _selectedSports.contains('volleyball') ? _selectedSports.remove('volleyball') : _selectedSports.add('volleyball'))),
                  ],
                ),

                // Football profile fields
                if (_selectedSports.contains('football')) ...[
                  const SizedBox(height: 20),
                  sectionLabel('Football Profile'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _footballPosition,
                    dropdownColor: AppTheme.cardBackground,
                    decoration: const InputDecoration(labelText: 'Position', prefixIcon: Icon(Icons.sports_soccer, color: AppTheme.accentOrange)),
                    items: ['Goalkeeper', 'Defender', 'Midfielder', 'Forward'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _footballPosition = v!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => _footballJersey = v,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Jersey Number', prefixIcon: Icon(Icons.tag, color: AppTheme.accentOrange)),
                  ),
                ],

                // Cricket profile fields
                if (_selectedSports.contains('cricket')) ...[
                  const SizedBox(height: 20),
                  sectionLabel('Cricket Profile'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _battingStyle,
                    dropdownColor: AppTheme.cardBackground,
                    decoration: const InputDecoration(labelText: 'Batting Style', prefixIcon: Icon(Icons.sports_cricket, color: AppTheme.accentOrange)),
                    items: ['Right-Hand', 'Left-Hand'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _battingStyle = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _bowlingStyle,
                    dropdownColor: AppTheme.cardBackground,
                    decoration: const InputDecoration(labelText: 'Bowling Style', prefixIcon: Icon(Icons.sports_cricket, color: AppTheme.accentOrange)),
                    items: ['Fast', 'Medium', 'Spin', 'None'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _bowlingStyle = v!),
                  ),
                ],

                // Volleyball profile fields
                if (_selectedSports.contains('volleyball')) ...[
                  const SizedBox(height: 20),
                  sectionLabel('Volleyball Profile'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _volleyballRole,
                    dropdownColor: AppTheme.cardBackground,
                    decoration: const InputDecoration(labelText: 'Role', prefixIcon: Icon(Icons.sports_volleyball, color: AppTheme.accentOrange)),
                    items: ['Setter', 'Libero', 'Outside Hitter', 'Middle Blocker', 'Opposite'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _volleyballRole = v!),
                  ),
                ],
              ],

              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange))
                    : ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentOrange,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('SAVE & CONTINUE', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
                      ),
              ),
              const SizedBox(height: 24),
            ],
          ),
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

Widget sectionLabel(String label) => Text(label, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.accentOrange));

class _RoleCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({required this.label, required this.icon, required this.value, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryGreen.withValues(alpha: 0.2) : AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppTheme.primaryGreen : Colors.white12, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? AppTheme.primaryGreen : Colors.white54, size: 28),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(color: selected ? Colors.white : Colors.white60, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SportChip extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _SportChip({required this.label, required this.icon, required this.value, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accentOrange.withValues(alpha: 0.15) : AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: selected ? AppTheme.accentOrange : Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: selected ? AppTheme.accentOrange : Colors.white54),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: selected ? AppTheme.accentOrange : Colors.white70, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
