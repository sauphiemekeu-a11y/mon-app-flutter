class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final int stockQuantity;
  final int lowStockThreshold;
  final String? imageUrl;
  final String? barcode;
  final DateTime updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stockQuantity,
    this.lowStockThreshold = 10,
    this.imageUrl,
    this.barcode,
    required this.updatedAt,
  });

  // Getters pour vérifier l'état du stock facilement
  bool get isLowStock => stockQuantity <= lowStockThreshold;
  bool get isOutOfStock => stockQuantity <= 0;

  // Création d'un produit depuis la base de données Supabase
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id']?.toString() ?? '',
      // Noms des colonnes exacts dans la base de données (en anglais)
      name: map['name'] ?? '',
      category: map['category']?.toString() ?? 'Divers',
      price: (map['price'] ?? 0).toDouble(),
      stockQuantity: map['stock_quantity'] ?? 0,
      
      // Valeurs optionnelles
      lowStockThreshold: 10, 
      imageUrl: map['image_url'] ?? map['imageUrl'],
      barcode: map['barcode']?.toString(),
      
      // Gestion de la date (utilise updated_at ou created_at selon ce qui existe)
      updatedAt: map['updated_at'] != null || map['created_at'] != null
          ? DateTime.tryParse((map['updated_at'] ?? map['created_at']).toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  // Alias pour assurer la compatibilité si tu utilises fromJson ailleurs
  factory Product.fromJson(Map<String, dynamic> json) => Product.fromMap(json);

  // Envoi des données vers Supabase
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'price': price,
      'stock_quantity': stockQuantity,
      'image_url': imageUrl,
      'barcode': barcode,
      // Note : id et updatedAt sont généralement gérés automatiquement par Supabase
    };
  }

  // Alias pour assurer la compatibilité si tu utilises toJson ailleurs
  Map<String, dynamic> toJson() => toMap();

  // Permet de cloner un produit en modifiant juste une ou plusieurs valeurs (ex: stock)
  Product copyWith({
    String? id,
    String? name,
    String? category,
    double? price,
    int? stockQuantity,
    int? lowStockThreshold,
    String? imageUrl,
    String? barcode,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      imageUrl: imageUrl ?? this.imageUrl,
      barcode: barcode ?? this.barcode,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}