import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';
import '../models/order.dart';
import '../models/product.dart';

class DatabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  // ========================================================
  // ---------------- PRODUITS / STOCK ----------------------
  // ========================================================

  /// Flux en temps réel (Stream) pour afficher tous les produits non supprimés
  Stream<List<Product>> streamProducts() {
    return _client
        .from('products')
        .stream(primaryKey: ['id'])
        .eq('isDeleted', false)
        .order('name')
        .map((rows) => rows.map((row) => Product.fromMap(row)).toList());
  }

  /// Flux pour récupérer uniquement les produits en rupture / faible stock
  Stream<List<Product>> streamLowStockProducts() {
    return streamProducts().map(
      (products) => products.where((p) => p.isLowStock).toList(),
    );
  }

  /// Ajouter un nouveau produit dans la base de données
  Future<Product> addProduct(Product product) async {
    try {
      final data = product.toMap();

      if (data.containsKey('barcode')) {
        data.remove('barcode');
      }

      data['isDeleted'] = false;

      debugPrint('⏳ [DATABASE] Tentative d\'ajout du produit: $data');

      final row = await _client
          .from('products')
          .insert(data)
          .select()
          .single();

      debugPrint('✅ [DATABASE] Produit ajouté avec succès: $row');
      return Product.fromMap(row);
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur lors de l\'ajout du produit: $e');
      debugPrint('Détails de l\'erreur: $stacktrace');
      rethrow;
    }
  }

  /// Mettre à jour un produit entier (stock ou informations)
  Future<void> updateProduct(Product product) async {
    try {
      final data = product.toMap();

      if (data.containsKey('barcode')) {
        data.remove('barcode');
      }

      debugPrint('⏳ [DATABASE] Tentative de mise à jour du produit ID: ${product.id}');
      debugPrint('Données envoyées: $data');

      final response = await _client
          .from('products')
          .update(data)
          .eq('id', product.id)
          .select();

      if (response.isEmpty) {
        debugPrint('⚠️ [DATABASE] ATTENTION : Aucun produit trouvé en base avec l\'ID "${product.id}".');
      } else {
        debugPrint('✅ [DATABASE] Produit mis à jour avec succès en base: $response');
      }
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur lors de la mise à jour du produit: $e');
      debugPrint('Détails de l\'erreur: $stacktrace');
      rethrow;
    }
  }

  /// Suppression logique (Soft Delete) : masque le produit dans l'application
  Future<void> deleteProduct(String productId) async {
    try {
      debugPrint('⏳ [DATABASE] Tentative de suppression logique du produit ID: $productId');

      await _client
          .from('products')
          .update({'isDeleted': true})
          .eq('id', productId);

      debugPrint('✅ [DATABASE] Produit masqué (supprimé) avec succès !');
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur lors de la suppression du produit: $e');
      debugPrint('Détails de l\'erreur: $stacktrace');
      rethrow;
    }
  }

  /// Suppression définitive (Hard Delete) : efface définitivement la ligne de la BDD
  Future<void> hardDeleteProduct(String productId) async {
    try {
      debugPrint('⏳ [DATABASE] Suppression définitive du produit ID: $productId');

      await _client
          .from('products')
          .delete()
          .eq('id', productId);

      debugPrint('✅ [DATABASE] Produit supprimé définitivement de Supabase !');
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur lors de la suppression définitive: $e');
      debugPrint('Détails de l\'erreur: $stacktrace');
      rethrow;
    }
  }

  // ========================================================
  // ---------------- COMMANDES -----------------------------
  // ========================================================

  /// Récupérer le flux de toutes les commandes (Admin)
  Stream<List<Order>> streamAllOrders() {
    return _client
        .from('commandes')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map((row) => Order.fromMap(row)).toList());
  }

  /// Commandes spécifiques à un client
  Stream<List<Order>> streamClientOrders(String clientId) {
    return _client
        .from('commandes')
        .stream(primaryKey: ['id'])
        .eq('user_id', clientId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((row) => Order.fromMap(row)).toList());
  }

  /// Commandes assignées à un livreur spécifique
  Stream<List<Order>> streamLivreurOrders(String livreurId) {
    return _client
        .from('commandes')
        .stream(primaryKey: ['id'])
        .eq('livreur_id', livreurId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((row) => Order.fromMap(row)).toList());
  }

  /// Commandes confirmées mais pas encore attribuées
  Stream<List<Order>> streamUnassignedOrders() {
    return _client
        .from('commandes')
        .stream(primaryKey: ['id'])
        .eq('status', 'confirmee')
        .order('created_at', ascending: false)
        .map((rows) => rows.map((row) => Order.fromMap(row)).toList());
  }

  /// Récupération des commandes disponibles ("confirmee") avec détails joints
  Future<List<Map<String, dynamic>>> getCommandesDisponiblesAvecDetails() async {
    try {
      debugPrint('⏳ [DATABASE] Récupération des commandes "confirmee" avec détails...');

      final response = await _client
          .from('commandes')
          .select('''
            *,
            profiles (phone),
            commande_items (quantite)
          ''')
          .eq('status', 'confirmee')
          .order('created_at', ascending: false);

      debugPrint('✅ [DATABASE] ${response.length} commande(s) récupérée(s) avec détails.');
      return List<Map<String, dynamic>>.from(response);
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur lors de la récupération détaillée des commandes : $e');
      debugPrint('Détails: $stacktrace');
      return [];
    }
  }

  /// Création complète d'une commande avec gestion et déduction des stocks
  Future<void> createOrder(Order order) async {
    try {
      debugPrint('⏳ 1. Début de la création de commande...');

      final orderResponse = await _client.from('commandes').insert({
        'user_id': order.clientId,
        'total': order.total,
        'status': order.status.name.split('.').last,
        'adresse_livraison': order.deliveryAddress,
        'client_phone': order.clientPhone,
        'total_items': order.items.fold(0, (sum, item) => sum + item.quantity),
      }).select().single();

      final newOrderId = orderResponse['id'];
      debugPrint('✅ 2. Commande globale créée avec succès (ID: $newOrderId)');

      if (order.items.isNotEmpty) {
        final itemsToInsert = order.items.map((item) => {
          'commande_id': newOrderId,
          'produit_id': item.productId.toString(),
          'quantite': item.quantity,
          'prix_unitaire': item.price,
        }).toList();

        await _client.from('commande_items').insert(itemsToInsert);
        debugPrint('✅ 3. ${itemsToInsert.length} articles insérés dans le détail.');

        for (final item in order.items) {
          final produitId = item.productId.toString();

          final produit = await _client
              .from('products')
              .select('stock_quantity')
              .eq('id', produitId)
              .single();

          final stockActuel = produit['stock_quantity'] as int;
          final nouveauStock = stockActuel - item.quantity;

          await _client
              .from('products')
              .update({'stock_quantity': nouveauStock})
              .eq('id', produitId);
        }
        debugPrint('✅ 4. Stocks mis à jour dans "products". Commande finalisée !');
      }
    } catch (e, stacktrace) {
      debugPrint('❌ ERREUR SUPABASE (createOrder) : $e');
      debugPrint('❌ DETAILS : $stacktrace');
      rethrow;
    }
  }

  /// Modifier le statut d'une commande
  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    try {
      debugPrint('⏳ [DATABASE] Mise à jour du statut commande ID: $orderId vers ${status.name}');
      await _client
          .from('commandes')
          .update({'status': status.name})
          .eq('id', orderId);
      debugPrint('✅ [DATABASE] Statut mis à jour avec succès.');
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur de mise à jour du statut: $e');
      debugPrint('Détails: $stacktrace');
      rethrow;
    }
  }

  /// Assigner un livreur à une commande
  Future<void> assignLivreur(String orderId, String livreurId) async {
    try {
      debugPrint('⏳ [DATABASE] Assignation livreur ID: $livreurId à la commande ID: $orderId');
      await _client.from('commandes').update({
        'livreur_id': livreurId,
        'status': OrderStatus.enLivraison.name,
      }).eq('id', orderId);
      debugPrint('✅ [DATABASE] Livreur assigné et statut passé en "enLivraison".');
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur d\'assignation du livreur: $e');
      debugPrint('Détails: $stacktrace');
      rethrow;
    }
  }

  /// Récupérer les commandes EN COURS d'un livreur spécifique
  Future<List<Map<String, dynamic>>> getCommandesLivreurEnCours(String livreurId) async {
    try {
      debugPrint('⏳ [DATABASE] Récupération des commandes en cours pour le livreur: $livreurId');
      final response = await _client
          .from('commandes')
          .select('''
            *,
            profiles (phone),
            commande_items (quantite)
          ''')
          .eq('livreur_id', livreurId)
          .neq('status', 'livree')
          .neq('status', 'annulee')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur commandes en cours livreur: $e');
      debugPrint('Détails: $stacktrace');
      return [];
    }
  }

  /// Récupérer l'HISTORIQUE des commandes livrées par un livreur
  Future<List<Map<String, dynamic>>> getCommandesLivreurHistorique(String livreurId) async {
    try {
      debugPrint('⏳ [DATABASE] Récupération de l\'historique pour le livreur: $livreurId');
      final response = await _client
          .from('commandes')
          .select('''
            *,
            profiles (phone),
            commande_items (quantite)
          ''')
          .eq('livreur_id', livreurId)
          .eq('status', 'livree')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur historique livreur: $e');
      debugPrint('Détails: $stacktrace');
      return [];
    }
  }

  // ========================================================
  // ---------------- UTILISATEURS / PROFILS ----------------
  // ========================================================

  /// Récupérer le flux de tous les profils utilisateurs
  Stream<List<AppUser>> streamUsers() {
    return _client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .map((rows) => rows.map((row) => AppUser.fromMap(row)).toList());
  }

  /// Modifier le rôle d'un utilisateur
  Future<void> updateUserRole(String userId, UserRole role) async {
    try {
      debugPrint('⏳ [DATABASE] Modification du rôle de l\'utilisateur $userId vers: ${role.name}');
      await _client
          .from('profiles')
          .update({'role': role.name})
          .eq('id', userId);
      debugPrint('✅ [DATABASE] Rôle utilisateur mis à jour !');
    } catch (e, stacktrace) {
      debugPrint('❌ [DATABASE] Erreur lors de la mise à jour du rôle: $e');
      debugPrint('Détails de l\'erreur: $stacktrace');
      rethrow;
    }
  }
}