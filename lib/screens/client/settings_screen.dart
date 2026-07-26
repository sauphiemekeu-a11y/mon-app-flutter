import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8.0, left: 8.0),
            child: Text('GÉNÉRAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
          ),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: AppTheme.primary,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notifications push'),
                  subtitle: const Text('Recevoir des alertes pour les commandes'),
                  value: _notificationsEnabled,
                  onChanged: (bool value) {
                    setState(() => _notificationsEnabled = value);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  activeColor: AppTheme.primary,
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Mode Sombre'),
                  value: _darkModeEnabled,
                  onChanged: (bool value) {
                    setState(() => _darkModeEnabled = value);
                    // Ici, vous pourrez lier cela à votre Provider de thème plus tard
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(bottom: 8.0, left: 8.0),
            child: Text('SÉCURITÉ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
          ),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Changer de mot de passe'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fonctionnalité à venir !')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}