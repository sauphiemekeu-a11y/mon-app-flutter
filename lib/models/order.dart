import 'order_item.dart';

enum OrderStatus { enAttente, confirmee, enPreparation, enLivraison, livree, annulee }

extension OrderStatusExtension on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.enAttente: return 'En attente';
      case OrderStatus.confirmee: return 'Confirmée';
      case OrderStatus.enPreparation: return 'En préparation';
      case OrderStatus.enLivraison: return 'En livraison';
      case OrderStatus.livree: return 'Livrée';
      case OrderStatus.annulee: return 'Annulée';
    }
  }

  static OrderStatus fromString(String value) {
    return OrderStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == value.toLowerCase(),
      orElse: () => OrderStatus.enAttente,
    );
  }
}

class Order {
  final String id;
  final String clientId;
  final String clientName;
  final String? clientPhone;
  final List<OrderItem> items;
  final OrderStatus status;
  final String? livreurId;
  final String deliveryAddress;
  final DateTime createdAt;
  
  final double? _dbTotal; 
  final int? _dbTotalItems; 

  Order({
    required this.id,
    required this.clientId,
    required this.clientName,
    this.clientPhone,
    required this.items,
    required this.status,
    this.livreurId,
    required this.deliveryAddress,
    required this.createdAt,
    double? dbTotal,
    int? dbTotalItems,
  }) : _dbTotal = dbTotal,
       _dbTotalItems = dbTotalItems;

  double get total {
    if (items.isNotEmpty) {
      return items.fold(0.0, (sum, item) => sum + item.total);
    }
    return _dbTotal ?? 0.0;
  }

  // C'est ce Getter que vous devez appeler dans votre interface
  int get totalItemsCount {
    if (items.isNotEmpty) {
      return items.fold(0, (sum, item) => sum + item.quantity);
    }
    return _dbTotalItems ?? 0;
  }

  factory Order.fromMap(Map<String, dynamic> map) {
    // 1. Gestion des articles (Jointures)
    final dynamic itemsData = map['commande_items'] ?? map['items'];
    final List<dynamic> rawItems = (itemsData is List) ? itemsData : [];
    
    List<OrderItem> parsedItems = [];
    int countedItemsFromJoin = 0;

    for (var e in rawItems) {
      if (e is Map) {
        final quantite = e['quantite'] ?? e['quantity'];
        if (quantite != null) {
          countedItemsFromJoin += int.tryParse(quantite.toString()) ?? 0;
        }
        try {
          parsedItems.add(OrderItem.fromMap(Map<String, dynamic>.from(e)));
        } catch (_) {}
      }
    }
    
    // 2. Gestion du téléphone (Jointures)
    String? phoneFromJoin;
    String name = map['client_name']?.toString() ?? 'Client';

    if (map['profiles'] is Map) {
      final profileMap = map['profiles'] as Map;
      phoneFromJoin = profileMap['phone']?.toString();
      name = profileMap['full_name']?.toString() ?? profileMap['name']?.toString() ?? name;
    } 
    else if (map['profiles'] is List && (map['profiles'] as List).isNotEmpty) {
      final profileMap = (map['profiles'] as List).first as Map;
      phoneFromJoin = profileMap['phone']?.toString();
    }

    return Order(
      id: map['id']?.toString() ?? '',
      clientId: map['user_id']?.toString() ?? map['client_id']?.toString() ?? '',
      clientName: name,
      
      // ✅ MAGIE ICI : On prend la colonne directe (Stream) prioritairement, sinon la jointure
      clientPhone: map['client_phone']?.toString() ?? phoneFromJoin,
      
      items: parsedItems,
      status: OrderStatusExtension.fromString(map['status']?.toString() ?? 'enAttente'),
      livreurId: map['livreur_id']?.toString(),
      deliveryAddress: map['adresse_livraison']?.toString() ?? map['delivery_address']?.toString() ?? '',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      dbTotal: double.tryParse(map['total']?.toString() ?? '0'),
      
      // ✅ MAGIE ICI : On prend la colonne 'total_items' si elle existe, sinon on calcule
      dbTotalItems: map['total_items'] != null 
          ? int.tryParse(map['total_items'].toString()) 
          : countedItemsFromJoin,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': clientId,
      'adresse_livraison': deliveryAddress,
      'status': status.name,
      'livreur_id': livreurId,
      'total': total, 
      'client_phone': clientPhone,
      'total_items': totalItemsCount,
    };
  }
}