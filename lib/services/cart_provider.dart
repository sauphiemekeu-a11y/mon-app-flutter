import 'package:flutter/foundation.dart';
import '../models/order_item.dart'; // Import de votre classe OrderItem mise à jour
import '../models/product.dart';

class CartProvider extends ChangeNotifier {
  // Stockage des articles sous forme de Map (clé : productId)
  final Map<String, OrderItem> _items = {};

  /// Retourne la liste des articles en lecture seule pour votre ListView
  List<OrderItem> get items => List.unmodifiable(_items.values);

  /// Retourne la Map brute si nécessaire pour d'autres parties du code (ex: création de commande)
  Map<String, OrderItem> get itemsMap => _items;

  /// Nombre d'articles distincts dans le panier.
  int get distinctCount => _items.length;

  /// Nombre total d'unités dans le panier (utilisé pour le badge du panier).
  int get itemCount => _items.values.fold(0, (sum, item) => sum + item.quantity);

  /// Vérifie si le panier est vide.
  bool get isEmpty => _items.isEmpty;

  /// Calcule le prix total de tous les articles du panier.
  double get total => _items.values.fold(0, (sum, item) => sum + item.total);

  /// Récupère la quantité d'un produit spécifique dans le panier.
  int quantityOf(String productId) => _items[productId]?.quantity ?? 0;

  /// Ajoute un produit ou incrémente sa quantité s'il existe déjà.
  void addProduct(Product product, {int quantity = 1}) {
    if (quantity <= 0) return;

    final existing = _items[product.id];
    final newQuantity = (existing?.quantity ?? 0) + quantity;

    _items[product.id] = OrderItem(
      // S'il existe déjà on garde son ID d'origine, sinon on en génère un nouveau
      id: existing?.id ?? DateTime.now().toString(),
      productId: product.id,
      productName: product.name,
      price: product.price,
      quantity: newQuantity,
      total: product.price * newQuantity,
      imageUrl: product.imageUrl ?? '', // <-- Si l'image est null, on passe une chaîne vide
    );

    notifyListeners();
  }

  /// Supprime complètement un produit du panier via son ID.
  void removeProduct(String productId) {
    if (_items.remove(productId) != null) {
      notifyListeners();
    }
  }

  /// Met à jour la quantité d'un produit existant.
  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeProduct(productId);
      return;
    }

    final existing = _items[productId];
    if (existing != null) {
      _items[productId] = OrderItem(
        id: existing.id,
        productId: existing.productId,
        productName: existing.productName,
        price: existing.price,
        quantity: quantity,
        total: existing.price * quantity, // <-- Recalcul automatique du total
        imageUrl: existing.imageUrl,      // <-- On conserve l'image
      );
      notifyListeners();
    }
  }

  /// Vide entièrement le panier.
  void clear() {
    if (_items.isNotEmpty) {
      _items.clear();
      notifyListeners();
    }
  }
}