import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _emailCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _editMode = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _emailCtrl.text = user?['email'] ?? '';
    _usernameCtrl.text = user?['username'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = auth.user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Profile Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 32),

              // Avatar
              Center(
                child: Stack(children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: const Color(0xFF0A84FF),
                    child: Text(
                      (user?['username'] ?? 'U').substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontSize: 36, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ]),
              ),

              const SizedBox(height: 8),
              Center(
                child: Text(user?['username'] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              ),
              Center(child: Text(user?['email'] ?? '', style: const TextStyle(color: Colors.grey))),

              const SizedBox(height: 32),

              // Profile edit section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Text('Account Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setState(() => _editMode = !_editMode),
                        child: Text(_editMode ? 'Cancel' : 'Edit'),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _formField('Email', _emailCtrl, enabled: _editMode, type: TextInputType.emailAddress),
                    const SizedBox(height: 12),
                    _formField('Username', _usernameCtrl, enabled: _editMode),
                    if (_editMode) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A84FF), foregroundColor: Colors.white),
                          onPressed: _updateProfile,
                          child: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),

              const SizedBox(height: 16),

              // Change password
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Change Password', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    _formField('Current Password', _oldPassCtrl, obscure: true),
                    const SizedBox(height: 12),
                    _formField('New Password', _newPassCtrl, obscure: true),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5E5CE6), foregroundColor: Colors.white),
                        onPressed: _changePassword,
                        child: const Text('Change Password'),
                      ),
                    ),
                  ]),
                ),
              ),

              const SizedBox(height: 16),

              // Appearance
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    const Icon(Icons.palette_outlined),
                    const SizedBox(width: 12),
                    const Text('Dark Mode', style: TextStyle(fontSize: 16)),
                    const Spacer(),
                    Switch(
                      value: theme.isDark,
                      onChanged: (_) => theme.toggleTheme(),
                      activeColor: const Color(0xFF0A84FF),
                    ),
                  ]),
                ),
              ),

              const SizedBox(height: 16),

              // Logout
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Logout', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    await auth.logout();
                    if (mounted) Navigator.pushReplacementNamed(context, '/login');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formField(String label, TextEditingController ctrl, {bool enabled = true, bool obscure = false, TextInputType type = TextInputType.text}) {
    return TextField(
      controller: ctrl,
      enabled: enabled,
      obscureText: obscure,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _updateProfile() async {
    await context.read<AuthProvider>().updateProfile(_emailCtrl.text, _usernameCtrl.text);
    setState(() => _editMode = false);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated!')));
  }

  void _changePassword() async {
    final success = await context.read<AuthProvider>().changePassword(_oldPassCtrl.text, _newPassCtrl.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(success ? 'Password changed!' : 'Failed to change password')),
      );
      if (success) { _oldPassCtrl.clear(); _newPassCtrl.clear(); }
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose(); _usernameCtrl.dispose(); _oldPassCtrl.dispose(); _newPassCtrl.dispose();
    super.dispose();
  }
}
