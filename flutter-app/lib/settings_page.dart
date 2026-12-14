import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neurahome/services/neurabot_api_service.dart';

class SettingsPage extends StatefulWidget {
  final bool isDarkTheme;
  final Function(bool) toggleTheme;

  const SettingsPage({
    super.key,
    required this.isDarkTheme,
    required this.toggleTheme,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late bool _isDark;
  bool _notificationsEnabled = true;
  bool _isCelsius = true;

  final NeuraBotApiService _neuraBotApiService = NeuraBotApiService();
  double _fuzzyThreshold = 80;

  @override
  void initState() {
    super.initState();
    _isDark = widget.isDarkTheme;
    _loadPreferences();
    _loadThreshold();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notifications') ?? true;
      _isCelsius = prefs.getBool('isCelsius') ?? true;
    });
  }

  Future<void> _savePreference(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _loadThreshold() async {
    try {
      final threshold = await _neuraBotApiService.getThreshold();
      if (mounted) {
        setState(() => _fuzzyThreshold = threshold.toDouble());
      }
    } catch (e) {
      debugPrint('Failed to load threshold: $e');
    }
  }

  Future<void> _updateThreshold(double value) async {
    try {
      final success = await _neuraBotApiService.updateThreshold(value.toInt());
      if (!mounted) return;
      if (success) {
        setState(() => _fuzzyThreshold = value);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Threshold updated to ${value.toInt()}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update threshold')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update threshold: $e')),
      );
    }
  }

  void _handleThemeToggle(bool value) {
    setState(() => _isDark = value);
    widget.toggleTheme(value);
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _performLogout();
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  Future<void> _performLogout() async {
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn().signOut();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out successfully')),
    );
  }

  void _changePassword() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      FirebaseAuth.instance
          .sendPasswordResetEmail(email: user.email!)
          .then((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent.')),
        );
      });
    }
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content:
            const Text('This will permanently delete your account. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteAccount();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount() async {
    try {
      await FirebaseAuth.instance.currentUser?.delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  void _openPolicy(String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: const Icon(Icons.person, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.displayName ?? 'NeuraHome User',
                        style: theme.textTheme.titleMedium),
                    Text(user?.email ?? 'No email',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SwitchListTile(
            value: _isDark,
            onChanged: _handleThemeToggle,
            title: const Text('Dark Theme'),
            secondary: Icon(
              _isDark ? Icons.dark_mode : Icons.light_mode,
              color: theme.colorScheme.primary,
            ),
          ),
          SwitchListTile(
            value: _notificationsEnabled,
            onChanged: (val) {
              setState(() => _notificationsEnabled = val);
              _savePreference('notifications', val);
            },
            title: const Text('Enable Notifications'),
            secondary:
                Icon(Icons.notifications, color: theme.colorScheme.primary),
          ),
          SwitchListTile(
            value: _isCelsius,
            onChanged: (val) {
              setState(() => _isCelsius = val);
              _savePreference('isCelsius', val);
            },
            title: Text('Temperature Unit: ${_isCelsius ? "°C" : "°F"}'),
            secondary: Icon(Icons.thermostat, color: theme.colorScheme.primary),
          ),
          const Divider(height: 48),
          ListTile(
            title: const Text('Fuzzy Matching Threshold'),
            subtitle: Slider(
              value: _fuzzyThreshold,
              min: 50,
              max: 100,
              divisions: 10,
              label: _fuzzyThreshold.toInt().toString(),
              onChanged: (value) => _updateThreshold(value),
            ),
          ),
          const Divider(height: 48),
          ListTile(
            leading: const Icon(Icons.lock_reset),
            title: const Text('Change Password'),
            onTap: _changePassword,
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Delete Account',
                style: TextStyle(color: Colors.red)),
            onTap: _confirmDeleteAccount,
          ),
          const Divider(height: 48),
          ListTile(
            leading: const Icon(Icons.privacy_tip),
            title: const Text('Privacy Policy'),
            onTap: () => _openPolicy("Privacy Policy",
                "We respect your data and protect your privacy."),
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Terms & Conditions'),
            onTap: () =>
                _openPolicy("Terms & Conditions", "Use this app responsibly."),
          ),
          const Divider(height: 48),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Log Out', style: TextStyle(color: Colors.red)),
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }
}
