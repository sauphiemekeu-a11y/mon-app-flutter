import 'package:flutter/material.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart'; // N'oubliez pas d'importer votre DatabaseService

class ProductCard extends StatefulWidget {
  final Product product;
  final VoidCallback? onTap;
  final Widget? trailing;

  const ProductCard({
    super.key, 
    required this.product, 
    this.onTap, 
    this.trailing,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  // 1. Déclaration de la variable de chargement
  bool _isLoading = false;

  // 2. Logique de suppression
  void _handleDelete() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      await DatabaseService().deleteProduct(widget.product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produit supprimé avec succès')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Calcul de la couleur en fonction du niveau de stock (nécessite l'utilisation de widget.product)
    final stockColor = widget.product.isOutOfStock
        ? AppTheme.danger
        : widget.product.isLowStock
            ? AppTheme.warning
            : AppTheme.success;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Icône d'inventaire
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.inventory_2_outlined, color: AppTheme.primary),
              ),
              const SizedBox(width: 14),
              
              // Informations du produit
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700, 
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${widget.product.category} · ${widget.product.price.toStringAsFixed(0)} FCFA',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(width: 10),
              
              // Affichage du trailing (boutons caisse) OU Badge de stock + Bouton supprimer
              widget.trailing ??
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Le badge de stock original
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: stockColor.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${widget.product.stockQuantity} en stock',
                          style: TextStyle(
                            color: stockColor, 
                            fontWeight: FontWeight.bold, 
                            fontSize: 12,
                          ),
                        ),
                      ),
                      
                      const SizedBox(width: 8),
                      
                      // 3. Le bouton de suppression avec gestion de l'état de chargement
                      _isLoading 
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(), // Minimise la taille du bouton
                              onPressed: _handleDelete,
                            ),
                    ],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}