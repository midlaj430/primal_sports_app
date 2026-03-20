import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/app_user.dart';
import '../providers/auth_provider.dart';
import '../providers/storage_provider.dart';
import '../screens/login_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isEditing = false;
  bool _isSaving = false;
  File? _newAvatarFile;
  final _picker = ImagePicker();
  late TextEditingController _nameController;

  // Editable sport fields
  String _footballPosition = 'Midfielder';
  String _footballJersey = '';
  String _battingStyle = 'Right-Hand';
  String _bowlingStyle = 'Fast';
  String _volleyballRole = 'Outside Hitter';
  final Set<String> _selectedSports = {};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUserData());
  }

  void _loadUserData() {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    _nameController.text = user.name;
    if (user.sportProfiles.football != null) {
      _selectedSports.add('football');
      _footballPosition = user.sportProfiles.football!.position.isNotEmpty ? user.sportProfiles.football!.position : 'Midfielder';
      _footballJersey = user.sportProfiles.football!.jerseyNum.toString();
    }
    if (user.sportProfiles.cricket != null) {
      _selectedSports.add('cricket');
      _battingStyle = user.sportProfiles.cricket!.battingStyle.isNotEmpty ? user.sportProfiles.cricket!.battingStyle : 'Right-Hand';
      _bowlingStyle = user.sportProfiles.cricket!.bowlingStyle.isNotEmpty ? user.sportProfiles.cricket!.bowlingStyle : 'Fast';
    }
    if (user.sportProfiles.volleyball != null) {
      _selectedSports.add('volleyball');
      _volleyballRole = user.sportProfiles.volleyball!.role.isNotEmpty ? user.sportProfiles.volleyball!.role : 'Outside Hitter';
    }
    setState(() {});
  }

  Future<void> _pickAvatar() async {
    final XFile? img = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (img != null) setState(() => _newAvatarFile = File(img.path));
  }

  Future<void> _saveChanges() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() => _isSaving = true);
    try {
      String? photoUrl = user.photoUrl;
      if (_newAvatarFile != null) {
        final storageRepo = ref.read(storageRepositoryProvider);
        photoUrl = await storageRepo.uploadFile(
          file: _newAvatarFile!,
          path: 'users/${user.uid}/avatar.jpg',
          bucket: 'primal_assets',
        );
      }

      final updated = UserModel(
        uid: user.uid,
        email: user.email,
        name: _nameController.text.trim(),
        photoUrl: photoUrl,
        status: user.status,
        fcmTokens: user.fcmTokens,
        profileComplete: true,
        createdAt: user.createdAt,
        roles: user.roles,
        sportProfiles: SportProfiles(
          football: _selectedSports.contains('football') && user.roles.isPlayer
              ? FootballProfile(position: _footballPosition, jerseyNum: int.tryParse(_footballJersey) ?? 0)
              : null,
          cricket: _selectedSports.contains('cricket') && user.roles.isPlayer
              ? CricketProfile(battingStyle: _battingStyle, bowlingStyle: _bowlingStyle)
              : null,
          volleyball: _selectedSports.contains('volleyball') && user.roles.isPlayer
              ? VolleyballProfile(role: _volleyballRole)
              : null,
        ),
      );

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(updated.toFirestore());
      setState(() { _isEditing = false; _newAvatarFile = null; });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profile updated!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _signOut() async {
    final navigator = Navigator.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('Sign Out', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to sign out?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign Out', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await ref.read(authUseCasesProvider).signOut();
      navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(authStateProvider);
    return userAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (user) {
        if (user == null) return const Scaffold(body: Center(child: Text('Not signed in')));
        final roleName = user.roles.isManager ? 'Manager' : user.roles.isPlayer ? 'Player' : 'Supporter';
        final roleColor = user.roles.isManager ? AppTheme.primaryGreen : user.roles.isPlayer ? AppTheme.accentOrange : Colors.blueAccent;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: AppBar(
            title: Text('My Profile', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
            actions: [
              if (!_isEditing)
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => setState(() => _isEditing = true),
                  tooltip: 'Edit Profile',
                ),
              if (_isEditing)
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () { setState(() { _isEditing = false; _newAvatarFile = null; }); _loadUserData(); },
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Avatar
                GestureDetector(
                  onTap: _isEditing ? _pickAvatar : null,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: AppTheme.cardBackground,
                        backgroundImage: _newAvatarFile != null
                            ? FileImage(_newAvatarFile!) as ImageProvider
                            : (user.photoUrl != null ? NetworkImage(user.photoUrl!) : null),
                        child: (_newAvatarFile == null && user.photoUrl == null)
                            ? const Icon(Icons.person, size: 60, color: Colors.white38)
                            : null,
                      ),
                      if (_isEditing)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: const BoxDecoration(color: AppTheme.accentOrange, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Role badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: roleColor),
                  ),
                  child: Text(roleName, style: TextStyle(color: roleColor, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                const SizedBox(height: 24),

                // Name field
                _isEditing
                    ? TextField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.white, fontSize: 18),
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline, color: AppTheme.accentOrange)),
                      )
                    : Text(user.name, style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),

                if (user.email != null) ...[
                  const SizedBox(height: 4),
                  Text(user.email!, style: const TextStyle(color: Colors.white54, fontSize: 13)),
                ],

                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: user.uid));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('✅ UID copied to clipboard!')),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('ID: ${user.uid.substring(0, 8)}...', style: const TextStyle(color: Colors.white38, fontSize: 11, fontFamily: 'monospace')),
                        const SizedBox(width: 8),
                        const Icon(Icons.copy, size: 14, color: Colors.white38),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                const Divider(color: Colors.white12),
                const SizedBox(height: 16),

                // Sport profiles
                if (user.roles.isPlayer) ...[
                  Align(alignment: Alignment.centerLeft, child: Text('Sport Profiles', style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white))),
                  const SizedBox(height: 12),

                  if (_isEditing) ...[
                    Wrap(spacing: 10, children: [
                      _SportChipSmall(label: 'Football', icon: Icons.sports_soccer, selected: _selectedSports.contains('football'), onTap: () => setState(() => _selectedSports.contains('football') ? _selectedSports.remove('football') : _selectedSports.add('football'))),
                      _SportChipSmall(label: 'Cricket', icon: Icons.sports_cricket, selected: _selectedSports.contains('cricket'), onTap: () => setState(() => _selectedSports.contains('cricket') ? _selectedSports.remove('cricket') : _selectedSports.add('cricket'))),
                      _SportChipSmall(label: 'Volleyball', icon: Icons.sports_volleyball, selected: _selectedSports.contains('volleyball'), onTap: () => setState(() => _selectedSports.contains('volleyball') ? _selectedSports.remove('volleyball') : _selectedSports.add('volleyball'))),
                    ]),
                    const SizedBox(height: 16),
                    if (_selectedSports.contains('football')) _buildFootballEditFields(),
                    if (_selectedSports.contains('cricket')) _buildCricketEditFields(),
                    if (_selectedSports.contains('volleyball')) _buildVolleyballEditFields(),
                  ] else ...[
                    if (user.sportProfiles.football != null)
                      _SportProfileCard(sport: 'Football', icon: Icons.sports_soccer, details: {'Position': user.sportProfiles.football!.position, 'Jersey': '#${user.sportProfiles.football!.jerseyNum}'}),
                    if (user.sportProfiles.cricket != null)
                      _SportProfileCard(sport: 'Cricket', icon: Icons.sports_cricket, details: {'Batting': user.sportProfiles.cricket!.battingStyle, 'Bowling': user.sportProfiles.cricket!.bowlingStyle}),
                    if (user.sportProfiles.volleyball != null)
                      _SportProfileCard(sport: 'Volleyball', icon: Icons.sports_volleyball, details: {'Role': user.sportProfiles.volleyball!.role}),
                    if (user.sportProfiles.football == null && user.sportProfiles.cricket == null && user.sportProfiles.volleyball == null)
                      const Text('No sport profiles yet. Tap Edit to add.', style: TextStyle(color: Colors.white38)),
                  ],
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 16),
                ],

                // Save / Sign out buttons
                if (_isEditing)
                  SizedBox(
                    width: double.infinity,
                    child: _isSaving
                        ? const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange))
                        : ElevatedButton.icon(
                            icon: const Icon(Icons.save, color: Colors.white),
                            label: Text('Save Changes', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange, padding: const EdgeInsets.symmetric(vertical: 14)),
                            onPressed: _saveChanges,
                          ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      label: const Text('Sign Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: _signOut,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFootballEditFields() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Football', style: GoogleFonts.outfit(color: AppTheme.accentOrange, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(initialValue: _footballPosition, dropdownColor: AppTheme.cardBackground, decoration: const InputDecoration(labelText: 'Position'), items: ['Goalkeeper', 'Defender', 'Midfielder', 'Forward'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(), onChanged: (v) => setState(() => _footballPosition = v!)),
    const SizedBox(height: 8),
    TextField(controller: TextEditingController(text: _footballJersey), onChanged: (v) => _footballJersey = v, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Jersey Number')),
    const SizedBox(height: 16),
  ]);

  Widget _buildCricketEditFields() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Cricket', style: GoogleFonts.outfit(color: AppTheme.accentOrange, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(initialValue: _battingStyle, dropdownColor: AppTheme.cardBackground, decoration: const InputDecoration(labelText: 'Batting Style'), items: ['Right-Hand', 'Left-Hand'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(), onChanged: (v) => setState(() => _battingStyle = v!)),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(initialValue: _bowlingStyle, dropdownColor: AppTheme.cardBackground, decoration: const InputDecoration(labelText: 'Bowling Style'), items: ['Fast', 'Medium', 'Spin', 'None'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(), onChanged: (v) => setState(() => _bowlingStyle = v!)),
    const SizedBox(height: 16),
  ]);

  Widget _buildVolleyballEditFields() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Volleyball', style: GoogleFonts.outfit(color: AppTheme.accentOrange, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(initialValue: _volleyballRole, dropdownColor: AppTheme.cardBackground, decoration: const InputDecoration(labelText: 'Role'), items: ['Setter', 'Libero', 'Outside Hitter', 'Middle Blocker', 'Opposite'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(), onChanged: (v) => setState(() => _volleyballRole = v!)),
    const SizedBox(height: 16),
  ]);

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}

class _SportProfileCard extends StatelessWidget {
  final String sport;
  final IconData icon;
  final Map<String, String> details;
  const _SportProfileCard({required this.sport, required this.icon, required this.details});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.primaryGreen.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: AppTheme.primaryGreen, size: 22),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sport, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15)),
              ...details.entries.map((e) => Text('${e.key}: ${e.value}', style: const TextStyle(color: Colors.white60, fontSize: 13))),
            ],
          ),
        ],
      ),
    );
  }
}

class _SportChipSmall extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _SportChipSmall({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accentOrange.withValues(alpha: 0.15) : AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppTheme.accentOrange : Colors.white24),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: selected ? AppTheme.accentOrange : Colors.white54),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: selected ? AppTheme.accentOrange : Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
