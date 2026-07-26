// Fichier : lib/models/order_item.dart

class OrderItem {
  final String id;
  final String productId;
  final String productName;
  final int quantity;
  final double price;
  final double total;
  final String imageUrl;

  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.total,
    required this.imageUrl,
  });

  /// Méthode 1 : Crée un objet OrderItem à partir des données JSON de Supabase/Base de données
  factory OrderItem.fromMap(Map<String, dynamic> map) {
    // On gère à la fois 'price' et 'unitPrice' au cas où vous auriez d'anciennes commandes enregistrées
    final double priceVal = (map['price'] ?? map['unitPrice'] ?? 0).toDouble();
    final int qtyVal = (map['quantity'] ?? 0) as int;

    return OrderItem(
      id: map['id']?.toString() ?? '',
      productId: map['productId']?.toString() ?? '',
      productName: map['productName'] ?? '',
      price: priceVal,
      quantity: qtyVal,
      total: (map['total'] ?? (priceVal * qtyVal)).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
    );
  }

  /// Méthode 2 : Convertit l'objet en JSON pour l'enregistrer dans Supabase/Base de données
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'price': price,
      'quantity': quantity,
      'total': total,
      'imageUrl': imageUrl,
    };
  }
}