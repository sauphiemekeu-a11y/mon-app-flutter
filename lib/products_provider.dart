import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/database_service.dart';

class ProductsProvider extends ChangeNotifier {
  List<Product> _products = [];
  StreamSubscription? _subscription;

  // Getters pour accéder aux produits et à leur nombre depuis l'interface
  List<Product> get products => _products;
  int get productsCount => _products.length;

  ProductsProvider() {
    _initStream();
  }

  /// Écoute le flux Supabase en arrière-plan pour garder la liste synchronisée
  void _initStream() {
    _subscription = DatabaseService().streamProducts().listen((productList) {
      _products = productList;
      notifyListeners();
    });
  }

  /// Réinitialise l'abonnement au Stream pour forcer l'actualisation des données
  Future<void> refresh() async {
    await _subscription?.cancel();
    _initStream();
    notifyListeners();
  }

  /// Suppression optimiste : retire le produit de l'écran immédiatement
  /// puis applique la modification en base de données en arrière-plan.
  Future<void> deleteProductOptimistically(String productId) async {
    // 1. Suppression locale instantanée pour réactivité immédiate de l'UI
    _products.removeWhere((p) => p.id == productId);
    notifyListeners();

    // 2. Traitement distant en arrière-plan via Supabase
    try {
      await DatabaseService().deleteProduct(productId);
    } catch (e) {
      debugPrint('Erreur lors de la suppression serveur: $e');
      // En cas d'échec (ex: perte réseau), le Stream réactualisera
      // automatiquement la liste lors de la prochaine reconnexion.
    }
  }

  @override
  void dispose() {
    _subscription?.cancel(); // Nettoyage de l'abonnement pour éviter les fuites mémoire
    super.dispose();
  }
}