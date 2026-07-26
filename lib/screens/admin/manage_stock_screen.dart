import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/database_service.dart';
import '../../widgets/product_card.dart';
import '../../theme/app_theme.dart';

class ManageStockScreen extends StatefulWidget {
  const ManageStockScreen({super.key});

  @override
  State<ManageStockScreen> createState() => _ManageStockScreenState();
}

class _ManageStockScreenState extends State<ManageStockScreen> {
  final DatabaseService _db = DatabaseService();

  // --- 1. SUPPRESSION DU PRODUIT ---
  Future<void> _confirmDelete(BuildContext context, Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce produit ?'),
        content: Text('« ${product.name} » sera masqué du catalogue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _db.deleteProduct(product.id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produit supprimé avec succès !')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de la suppression : $e')),
      );
    }
  }

  // --- 2. AJUSTEMENT RAPIDE DU STOCK (- / +) ---
  Future<void> _adjustStock(BuildContext context, Product product, int delta) async {
    final int newStock = product.stockQuantity + delta;
    if (newStock < 0) return;

    try {
      await _db.updateProduct(product.copyWith(
        stockQuantity: newStock,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de la mise à jour du stock : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion du stock'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: () {
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Données actualisées'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau produit'),
      ),
      body: StreamBuilder<List<Product>>(
        stream: _db.streamProducts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: AppTheme.danger)),
            );
          }
          final products = snapshot.data ?? [];
          if (products.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 48, color: AppTheme.textMuted.withOpacity(0.6)),
                  const SizedBox(height: 12),
                  const Text('Aucun produit. Ajoute-en un !', style: TextStyle(color: AppTheme.textMuted)),
                ],
              ),
            );
          }

          // --- REFRESH INDICATOR FUSIONNÉ ---
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {});
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return ProductCard(
                  product: product,
                  onTap: () => _showProductForm(context, product: product),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: product.stockQuantity > 0 ? () => _adjustStock(context, product, -1) : null,
                      ),
                      Text('${product.stockQuantity}', style: const TextStyle(color: AppTheme.textPrimary)),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => _adjustStock(context, product, 1),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                        onPressed: () => _confirmDelete(context, product),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  // --- 3. FORMULAIRE D'AJOUT ET MODIFICATION ---
  void _showProductForm(BuildContext context, {Product? product}) {
    final nameCtrl = TextEditingController(text: product?.name);
    final categoryCtrl = TextEditingController(text: product?.category);
    final priceCtrl = TextEditingController(text: product?.price.toString());
    final stockCtrl = TextEditingController(text: product?.stockQuantity.toString());
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> submit() async {
            if (!formKey.currentState!.validate()) return;
            setSheetState(() => isSaving = true);
            try {
              if (product == null) {
                // Création d'un nouveau produit
                await _db.addProduct(Product(
                  id: '', // Id auto-géré par le backend
                  name: nameCtrl.text.trim(),
                  category: categoryCtrl.text.trim(),
                  price: double.parse(priceCtrl.text.trim().replaceAll(',', '.')),
                  stockQuantity: int.parse(stockCtrl.text.trim()),
                  updatedAt: DateTime.now(),
                ));

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Produit ajouté avec succès !')),
                  );
                }
              } else {
                // Modification d'un produit existant
                await _db.updateProduct(product.copyWith(
                  name: nameCtrl.text.trim(),
                  category: categoryCtrl.text.trim(),
                  price: double.parse(priceCtrl.text.trim().replaceAll(',', '.')),
                  stockQuantity: int.parse(stockCtrl.text.trim()),
                ));

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Produit mis à jour !')),
                  );
                }
              }
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (e) {
              setSheetState(() => isSaving = false);
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(content: Text("Échec de l'enregistrement : $e")),
              );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Text(
                    product == null ? 'Nouveau produit' : 'Modifier le produit',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: const InputDecoration(labelText: 'Nom du produit'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: categoryCtrl,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Prix (FCFA)'),
                          validator: (v) {
                            final value = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                            return (value == null || value <= 0) ? 'Invalide' : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: stockCtrl,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock initial'),
                          validator: (v) {
                            final value = int.tryParse((v ?? '').trim());
                            return (value == null || value < 0) ? 'Invalide' : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isSaving ? null : submit,
                    child: isSaving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(product == null ? 'Ajouter' : 'Enregistrer'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}