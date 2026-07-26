import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../services/database_service.dart';
import '../../theme/app_theme.dart';

class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({super.key});

  Future<void> _changeRole(BuildContext context, DatabaseService db, AppUser user, UserRole newRole) async {
    try {
      await db.updateUserRole(user.id, newRole);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.fullName} est maintenant ${newRole.label.toLowerCase()}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de la mise à jour du rôle : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService();

    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs & rôles')),
      body: StreamBuilder<List<AppUser>>(
        stream: db.streamUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: AppTheme.danger)),
            );
          }
          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return const Center(
              child: Text('Aucun utilisateur pour le moment', style: TextStyle(color: AppTheme.textMuted)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryContainer,
                    child: Text(
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                      style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800),
                    ),
                  ),
                  title: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                  subtitle: Text(user.email, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5)),
                  trailing: DropdownButton<UserRole>(
                    value: user.role,
                    dropdownColor: AppTheme.surfaceElevated,
                    underline: const SizedBox(),
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13.5),
                    items: UserRole.values
                        .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                        .toList(),
                    onChanged: (newRole) {
                      if (newRole != null && newRole != user.role) {
                        _changeRole(context, db, user, newRole);
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
