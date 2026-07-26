import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../services/cart_provider.dart';
import '../../theme/app_theme.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    // On s'assure que la quantité max est comprise entre 1 et 99 en fonction du stock
    final maxQty = product.stockQuantity.clamp(1, 99);

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image en grand (Issue du Code 2)
            SizedBox(
              height: 300,
              width: double.infinity,
              child: Image.network(
                product.imageUrl ?? '', // <-- Si l'image est null, on passe une chaîne vide, // Assurez-vous d'avoir imageUrl dans votre modèle Product
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppTheme.primaryContainer,
                  child: const Icon(Icons.broken_image, size: 100, color: AppTheme.textMuted),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tag de la catégorie (Issu du Code 1)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      product.category,
                      style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Nom du produit
                  Text(
                    product.name,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  // Prix
                  Text(
                    '${product.price.toStringAsFixed(0)} FCFA',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primary),
                  ),
                  const SizedBox(height: 16),
                  // Statut du stock (Issu du Code 1)
                  Row(
                    children: [
                      Icon(
                        product.isOutOfStock
                            ? Icons.cancel_outlined
                            : product.isLowStock
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline,
                        size: 18,
                        color: product.isOutOfStock
                            ? AppTheme.danger
                            : product.isLowStock
                                ? AppTheme.warning
                                : AppTheme.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        product.isOutOfStock
                            ? 'Rupture de stock'
                            : '${product.stockQuantity} unité(s) disponible(s)',
                        style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Sélecteur de quantité (Issu du Code 1 - Masqué si en rupture)
                  if (!product.isOutOfStock) ...[
                    const Text('Quantité', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary, fontSize: 16)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _qtyButton(Icons.remove, () {
                          if (_quantity > 1) setState(() => _quantity--);
                        }),
                        Container(
                          width: 50,
                          alignment: Alignment.center,
                          child: Text(
                            '$_quantity',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                          ),
                        ),
                        _qtyButton(Icons.add, () {
                          if (_quantity < maxQty) setState(() => _quantity++);
                        }),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Description (Issue du Code 2)
                  const Text('Description', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text(
                    'Ce produit est d\'excellente qualité. Parfait pour vos besoins quotidiens.', 
                    style: TextStyle(color: AppTheme.textPrimary, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Bouton Ajouter au panier fixé en bas (Issu du Code 2 avec la logique du Code 1)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            // Désactivé si en rupture de stock
            onPressed: product.isOutOfStock
                ? null
                : () {
                    context.read<CartProvider>().addProduct(product, quantity: _quantity);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$_quantity x ${product.name} ajouté(s) au panier')),
                    );
                    Navigator.pop(context); // Retourne au dashboard
                  },
            icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
            label: Text(
              product.isOutOfStock ? 'Indisponible' : 'Ajouter au panier', 
              style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)
            ),
          ),
        ),
      ),
    );
  }

  // Widget personnalisé pour les boutons + et -
  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.primary.withOpacity(0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.primary, size: 18),
      ),
    );
  }
}