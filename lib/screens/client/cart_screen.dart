// Fichier : lib/screens/client/cart_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/cart_provider.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _addressCtrl = TextEditingController();
  bool _isPlacingOrder = false;

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final auth = context.watch<AuthService>();

    // CORRECTION ERREUR 1 : cart.items est déjà une List, pas besoin de ".values" !
    final cartItems = cart.items;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon panier')),
      body: cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // CORRECTION ERREUR 3 : Utilisation de withValues au lieu du déprécié withOpacity
                  Icon(
                    Icons.shopping_cart_outlined, 
                    size: 64, 
                    color: AppTheme.textMuted.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Votre panier est vide', 
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 16),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: cartItems.length,
                    itemBuilder: (context, i) {
                      final item = cartItems[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                item.imageUrl,
                                width: 50, 
                                height: 50, 
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 50, 
                                  height: 50, 
                                  color: AppTheme.primaryContainer,
                                  child: const Icon(Icons.image, color: AppTheme.textMuted),
                                ),
                              ),
                            ),
                            title: Text(
                              item.productName, 
                              style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${item.price.toStringAsFixed(0)} FCFA',
                              style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppTheme.danger, size: 20),
                                  onPressed: () {
                                    cart.removeProduct(item.productId);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 22),
                                  onPressed: () => cart.updateQuantity(item.productId, item.quantity - 1),
                                ),
                                Text(
                                  '${item.quantity}', 
                                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 22),
                                  onPressed: () => cart.updateQuantity(item.productId, item.quantity + 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                
                // Formulaire de validation
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    boxShadow: AppTheme.cardShadow, 
                    border: const Border(top: BorderSide(color: AppTheme.border)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _addressCtrl,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Adresse de livraison',
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total', 
                              style: TextStyle(fontSize: 18, color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${cart.total.toStringAsFixed(0)} FCFA',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isPlacingOrder ? null : () => _placeOrder(context, cart, auth),
                          child: _isPlacingOrder
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  'Valider la commande', 
                                  style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _placeOrder(BuildContext context, CartProvider cart, AuthService auth) async {
    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Merci de renseigner une adresse de livraison')),
      );
      return;
    }
    if (auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session expirée, merci de vous reconnecter.')),
      );
      return;
    }

    setState(() => _isPlacingOrder = true);

    try {
      final order = Order(
        id: '', // généré par la base de données
        clientId: auth.currentUser!.id,
        clientName: auth.currentUser!.fullName,
        clientPhone: auth.currentUser!.phone ?? 'Non renseigné', // <-- CHAMP INTÉGRÉ ICI !
        // CORRECTION ERREUR 2 : Les types sont maintenant 100% identiques !
        items: cart.items, 
        status: OrderStatus.confirmee,
        deliveryAddress: _addressCtrl.text.trim(),
        createdAt: DateTime.now(),
      );

      await DatabaseService().createOrder(order);

      cart.clear();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande passée avec succès ! 🎉')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de la commande : $e')),
      );
      debugPrint('Erreur lors de la création de la commande : $e');
    } finally {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
      }
    }
  }
}