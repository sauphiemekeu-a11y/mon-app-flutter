// Fichier : lib/services/auth_service.dart

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

class AuthService extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  AppUser? _currentUser;
  bool _isLoading = true;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;

  AuthService() {
    // Charge le profil si une session existe déjà (ex: redémarrage app)
    _loadProfileIfSession();

    // Écoute les changements d'état d'authentification
    _client.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session == null) {
        _currentUser = null;
        _isLoading = false;
        notifyListeners();
      } else {
        _loadProfile(session.user.id);
      }
    });
  }

  Future<void> _loadProfileIfSession() async {
    final session = _client.auth.currentSession;
    if (session != null) {
      await _loadProfile(session.user.id);
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================================================================
  // 👉 CORRECTION CRITIQUE ICI : Utilisation de .maybeSingle() + Auto-Réparation
  // =========================================================================
  Future<void> _loadProfile(String userId) async {
    try {
      // 1. On utilise .maybeSingle() au lieu de .single() pour éviter l'erreur PGRST116 (0 rows)
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data != null) {
        _currentUser = AppUser.fromMap(data);
      } else {
        // 2. AUTO-RÉPARATION : Si le compte n'a pas de ligne dans `profiles` (à cause
        // d'une coupure réseau 525 ou d'un vieux compte), on la recrée à la volée !
        debugPrint('⚠️ Profil introuvable dans la BD pour $userId. Auto-réparation en cours...');
        final authUser = _client.auth.currentUser;

        if (authUser != null) {
          final newProfileData = {
            'id': authUser.id,
            'email': authUser.email ?? '',
            'full_name': authUser.userMetadata?['full_name'] ?? 'Utilisateur',
            'role': authUser.userMetadata?['role'] ?? 'client',
            'phone': authUser.userMetadata?['phone'],
            'created_at': DateTime.now().toIso8601String(),
          };

          // On force l'insertion dans la table profiles
          await _client.from('profiles').upsert(newProfileData);
          _currentUser = AppUser.fromMap(newProfileData);
          debugPrint('✅ Profil réparé et inséré avec succès !');
        }
      }
    } on PostgrestException catch (e) {
      // 3. Capture des erreurs serveurs / réseau (ex: Erreur Cloudflare 525 SSL)
      debugPrint('🌐 Erreur serveur Supabase : ${e.message} (Code: ${e.code})');
      _currentUser = null;
    } catch (e) {
      debugPrint('❌ Erreur inattendue dans _loadProfile : $e');
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Connexion avec email / mot de passe.
  /// Retourne `null` en cas de succès, sinon un message d'erreur lisible.
  Future<String?> login(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      return 'Merci de renseigner un email et un mot de passe.';
    }
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (response.user != null) {
        await _loadProfile(response.user!.id);
      }
      return null;
    } on AuthException catch (e) {
      return _mapAuthError(e.message);
    } catch (e) {
      return 'Connexion impossible. Vérifiez votre réseau et réessayez.';
    }
  }

  /// Inscription. Par défaut le rôle "client" est attribué.
  Future<String?> register({
    required String email,
    required String password,
    required String fullName,
    UserRole role = UserRole.client,
    String? phone,
  }) async {
    if (fullName.trim().isEmpty) {
      return 'Merci de renseigner votre nom complet.';
    }

    final cleanPhone = (phone?.trim().isEmpty ?? true) ? null : phone!.trim();

    try {
      // En transmettant "data", Supabase propage ces infos au trigger qui remplit `profiles`.
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': cleanPhone,
          'role': role.name,
        },
      );

      if (response.user == null) {
        return "Erreur lors de la création du compte.";
      }

      final newUser = AppUser(
        id: response.user!.id,
        email: email.trim(),
        fullName: fullName.trim(),
        role: role,
        phone: cleanPhone,
        createdAt: DateTime.now(),
      );

      // Sécurité complémentaire : Mise à jour manuelle (Upsert) pour garantir 
      // que le numéro s'inscrive dans `profiles`, même si le trigger SQL a eu un raté !
      await _client.from('profiles').upsert({
        'id': newUser.id,
        'email': newUser.email,
        'full_name': newUser.fullName,
        'phone': newUser.phone,
        'role': newUser.role.name,
        'created_at': newUser.createdAt.toIso8601String(),
      });

      _currentUser = newUser;
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return _mapAuthError(e.message);
    } on PostgrestException catch (e) {
      return "Erreur base de données : ${e.message}";
    } catch (e) {
      return "Une erreur inattendue est survenue. Réessayez.";
    }
  }

  Future<void> logout() async {
    await _client.auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  String _mapAuthError(String message) {
    if (message.contains('Invalid login credentials')) {
      return 'Email ou mot de passe incorrect.';
    }
    if (message.contains('already registered')) {
      return 'Cet email est déjà utilisé.';
    }
    if (message.contains('Password should be')) {
      return 'Le mot de passe est trop faible (6 caractères min).';
    }
    if (message.toLowerCase().contains('email')) {
      return 'Adresse email invalide.';
    }
    return message;
  }
}