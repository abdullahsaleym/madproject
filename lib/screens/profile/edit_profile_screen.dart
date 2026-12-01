import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _programs = ['BS-IT', 'BS-CS', 'BS-SE', 'BBA', 'BS-EE'];
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _program = 'BS-IT';
  int _semester = 1;
  bool _loading = false;
  AppUser? _user;

  @override
  void initState() {
    super.initState();
    AuthService.instance.loadCurrentUser().then((u) {
      if (!mounted) return;
      setState(() {
        _user = u;
        _name.text = u.name;
        _phone.text = u.phone;
        _program = _programs.contains(u.program) ? u.program : _programs.first;
        _semester = u.semester.clamp(1, 8);
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      showSnack(context, 'Enter your name.', icon: Icons.info_rounded, color: AppColors.warning);
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.updateProfile(
          name: _name.text, phone: _phone.text, program: _program, semester: _semester);
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, 'Profile updated.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Profile')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    gradient: AppGradients.brand,
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration:
                        const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Avatar(user.name, radius: 50),
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Material(
                    shape: const CircleBorder(),
                    color: AppColors.accent,
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => showSnack(context, 'Profile photos are coming soon.',
                          icon: Icons.photo_camera_rounded, color: AppColors.accent),
                      child: const Padding(
                        padding: EdgeInsets.all(9),
                        child: Icon(Icons.photo_camera_rounded, size: 18, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          SoftCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                      labelText: 'Full name', prefixIcon: Icon(Icons.person_rounded)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  initialValue: user.email,
                  enabled: false,
                  decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                      suffixIcon: Icon(Icons.verified_rounded, color: AppColors.found)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(
                      labelText: 'Phone (optional)',
                      helperText: 'Shared only after ownership is verified',
                      prefixIcon: Icon(Icons.phone_rounded)),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _program,
                        decoration: const InputDecoration(
                            labelText: 'Program', prefixIcon: Icon(Icons.school_rounded)),
                        items: [
                          for (final p in _programs)
                            DropdownMenuItem(value: p, child: Text(p)),
                        ],
                        onChanged: (v) => setState(() => _program = v ?? _program),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        initialValue: _semester,
                        decoration: const InputDecoration(labelText: 'Semester'),
                        items: [
                          for (var s = 1; s <= 8; s++)
                            DropdownMenuItem(value: s, child: Text('$s')),
                        ],
                        onChanged: (v) => setState(() => _semester = v ?? _semester),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          GradientButton(
            label: 'Save Changes',
            icon: Icons.check_rounded,
            loading: _loading,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
