import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/app_user.dart';
import 'auth/login_screen.dart';
import 'admin/admin_dashboard.dart';
import 'employee/employee_dashboard.dart';
import 'livreur/livreur_dashboard.dart';
import 'client/client_dashboard.dart';

/// Point d'entrée après le splash : redirige vers le bon écran
/// selon que l'utilisateur est connecté, et selon son rôle.
class RoleRouter extends StatelessWidget {
  const RoleRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    if (auth.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }

    switch (auth.currentUser!.role) {
      case UserRole.admin:
        return const AdminDashboard();
      case UserRole.employe:
        return const EmployeeDashboard();
      case UserRole.livreur:
        return const LivreurDashboard();
      case UserRole.client:
        return const ClientDashboard();
    }
  }
}
