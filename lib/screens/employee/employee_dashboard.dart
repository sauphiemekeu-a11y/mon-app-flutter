import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/product.dart';
import '../../theme/app_theme.dart';
import '../../widgets/product_card.dart';

class EmployeeDashboard extends StatefulWidget {
  const EmployeeDashboard({super.key});

  @override
  State<EmployeeDashboard> createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  int _currentIndex = 0;

  final List<Widget> _views = const [
    PosView(),       // Onglet 0 : La Caisse
    InventoryView(), // Onglet 1 : L'Inventaire
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _views,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
            label: 'Caisse',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Inventaire',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// ONGLET 1 : LA CAISSE (Point of Sale)
// ==========================================
class PosView extends StatefulWidget {
  const PosView({super.key});

  @override
  State<PosView> createState() => _PosViewState();
}

class _PosViewState extends State<PosView> {
  final _db = DatabaseService();
  final _searchCtrl = TextEditingController();

  String _search = '';
  bool _isCheckingOut = false;

  // 🔹 Utilisation des IDs pour garantir une gestion exacte des clés et quantités
  final Map<String, int> _cartQuantities = {};
  final Map<String, Product> _cartProducts = {};

  double get _cartTotal {
    double total = 0.0;
    _cartQuantities.forEach((id, qty) {
      final product = _cartProducts[id];
      if (product != null) {
        total += product.price * qty;
      }
    });
    return total;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _addToCart(Product product) {
    setState(() {
      final currentQty = _cartQuantities[product.id] ?? 0;
      if (currentQty < product.stockQuantity) {
        _cartQuantities[product.id] = currentQty + 1;
        _cartProducts[product.id] = product;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock insuffisant !')),
        );
      }
    });
  }

  void _removeFromCart(Product product) {
    setState(() {
      final currentQty = _cartQuantities[product.id] ?? 0;
      if (currentQty > 1) {
        _cartQuantities[product.id] = currentQty - 1;
      } else {
        _cartQuantities.remove(product.id);
        _cartProducts.remove(product.id);
      }
    });
  }

  void _clearCart() {
    setState(() {
      _cartQuantities.clear();
      _cartProducts.clear();
    });
  }

  void _showQuantityDialog(Product product) {
    final currentInCart = _cartQuantities[product.id] ?? 0;
    final qtyCtrl = TextEditingController(
      text: currentInCart > 0 ? '$currentInCart' : '1',
    );

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text('Quantité : ${product.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stock disponible : ${product.stockQuantity}',
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Quantité désirée',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (qty <= 0) {
                  setState(() {
                    _cartQuantities.remove(product.id);
                    _cartProducts.remove(product.id);
                  });
                  Navigator.pop(dialogCtx);
                } else if (qty <= product.stockQuantity) {
                  setState(() {
                    _cartQuantities[product.id] = qty;
                    _cartProducts[product.id] = product;
                  });
                  Navigator.pop(dialogCtx);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Stock insuffisant ! (Max: ${product.stockQuantity})')),
                  );
                }
              },
              child: const Text('Valider'),
            ),
          ],
        );
      },
    );
  }

  // 🔹 IMPRESSION PHYSIQUE OU PDF DE LA FACTURE
  Future<void> _generateAndPrintReceipt({
    required String employeeName,
    required String dateStr,
    required Map<Product, int> items,
    required double total,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80, // Format Ticket de caisse 80mm
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'SUPERGEST EXPRESS',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text('Caissier(e) : $employeeName', style: const pw.TextStyle(fontSize: 10)),
              pw.Text('Date : $dateStr', style: const pw.TextStyle(fontSize: 10)),
              pw.Divider(),
              pw.Text('DÉTAILS DES ACHATS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              pw.SizedBox(height: 4),
              ...items.entries.map((e) {
                final product = e.key;
                final qty = e.value;
                final subTotal = product.price * qty;
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        child: pw.Text('${product.name} x$qty', style: const pw.TextStyle(fontSize: 10)),
                      ),
                      pw.Text('${subTotal.toStringAsFixed(0)} F', style: const pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                );
              }),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TOTAL PAYÉ :', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  pw.Text(
                    '${total.toStringAsFixed(0)} FCFA',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Center(
                child: pw.Text('Merci pour votre confiance !', style: const pw.TextStyle(fontSize: 9)),
              ),
            ],
          );
        },
      ),
    );

    // Ouvre la boîte d'impression système (imprimante Bluetooth/Thermique ou enregistrement PDF)
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Facture_$dateStr',
    );
  }

  // 🔹 ENCAISSEMENT + IMPRESSION + MISE À JOUR DES STOCKS
  Future<void> _checkoutAndPrint() async {
    if (_cartQuantities.isEmpty || _isCheckingOut) return;

    final auth = context.read<AuthService>();
    final employeeName = auth.currentUser?.fullName ?? 'Caissier';
    final now = DateTime.now();
    final formattedDate = "${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} à ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";

    // Capture de l'état actuel du panier
    final Map<Product, int> cartItemsSnapshot = {};
    _cartQuantities.forEach((id, qty) {
      final product = _cartProducts[id];
      if (product != null) cartItemsSnapshot[product] = qty;
    });
    final totalPaidSnapshot = _cartTotal;

    // Écran d'Aperçu avant Impression/Paiement
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        title: Column(
          children: const [
            Icon(Icons.receipt_long, size: 48, color: AppTheme.primary),
            SizedBox(height: 8),
            Text('FACTURE CLIENT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('SuperGest Express', style: TextStyle(fontSize: 14, color: AppTheme.textMuted)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                Text('Vendeur : $employeeName', style: const TextStyle(fontWeight: FontWeight.w500)),
                Text('Date : $formattedDate', style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                const Divider(),
                const Text('Articles achetés :', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...cartItemsSnapshot.entries.map((entry) {
                  final p = entry.key;
                  final qty = entry.value;
                  final subTotal = p.price * qty;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('${p.name} (x$qty)', style: const TextStyle(fontSize: 14)),
                        ),
                        Text('${subTotal.toStringAsFixed(0)} F', style: const TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
                  );
                }),
                const Divider(thickness: 1.5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('TOTAL À PAYER :', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      '${totalPaidSnapshot.toStringAsFixed(0)} F',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.print),
            label: const Text('Imprimer & Encaisser'),
            onPressed: () => Navigator.pop(dialogCtx, true),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isCheckingOut = true);

    try {
      // 1. Lancer la boîte de dialogue d'impression
      await _generateAndPrintReceipt(
        employeeName: employeeName,
        dateStr: formattedDate,
        items: cartItemsSnapshot,
        total: totalPaidSnapshot,
      );

      // 2. Décrémenter exactement les quantités achetées dans la base de données
      for (var entry in cartItemsSnapshot.entries) {
        final product = entry.key;
        final qtyDeducted = entry.value; // Quantité exacte (ex: 2)
        final newStock = product.stockQuantity - qtyDeducted;

        await _db.updateProduct(product.copyWith(
          stockQuantity: newStock < 0 ? 0 : newStock,
        ));
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paiement validé, facture imprimée et stock mis à jour !')),
      );
      _clearCart();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du traitement : $e')),
      );
    } finally {
      if (mounted) setState(() => _isCheckingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Caisse — ${auth.currentUser?.fullName.split(' ').first ?? ''}'),
        actions: [
          if (_cartQuantities.isNotEmpty)
            IconButton(
              tooltip: 'Vider la caisse',
              icon: const Icon(Icons.remove_shopping_cart),
              onPressed: _clearCart,
            ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthService>().logout(),
          ),
        ],
      ),
      body: StreamBuilder<List<Product>>(
        stream: _db.streamProducts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allProducts = snapshot.data ?? [];

          // Mise à jour des références produits locales au fil des émissions du Stream
          for (var p in allProducts) {
            if (_cartProducts.containsKey(p.id)) {
              _cartProducts[p.id] = p;
            }
          }

          var products = allProducts
              .where((p) => p.name.toLowerCase().contains(_search.toLowerCase()))
              .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher pour vendre...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: products.isEmpty
                    ? const Center(child: Text('Aucun produit trouvé', style: TextStyle(color: AppTheme.textMuted)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          final cartQty = _cartQuantities[product.id] ?? 0;

                          return InkWell(
                            onTap: () => _showQuantityDialog(product),
                            borderRadius: BorderRadius.circular(12),
                            child: ProductCard(
                              product: product,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: cartQty > 0 ? () => _removeFromCart(product) : null,
                                  ),
                                  Text(
                                    '$cartQty / ${product.stockQuantity}',
                                    style: TextStyle(
                                      fontWeight: cartQty > 0 ? FontWeight.bold : FontWeight.normal,
                                      color: cartQty > 0 ? AppTheme.primary : AppTheme.textMuted,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => _addToCart(product),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _cartQuantities.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total: ${_cartTotal.toStringAsFixed(0)} FCFA',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    ElevatedButton.icon(
                      onPressed: _isCheckingOut ? null : _checkoutAndPrint,
                      icon: _isCheckingOut
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.print),
                      label: const Text('Encaisser'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

// ==========================================
// ONGLET 2 : L'INVENTAIRE (Ajout & Stocks)
// ==========================================
class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final _db = DatabaseService();
  String _search = '';

  Future<void> _adjustLocalStock(Product product, int delta) async {
    final int newStock = product.stockQuantity + delta;
    if (newStock < 0) return;

    try {
      await _db.updateProduct(product.copyWith(
        stockQuantity: newStock,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  void _showAddProductDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> submit() async {
            if (!formKey.currentState!.validate()) return;
            setDialogState(() => isSaving = true);
            try {
              final product = Product(
                id: '',
                name: nameCtrl.text.trim(),
                category: categoryCtrl.text.trim(),
                price: double.parse(priceCtrl.text.trim().replaceAll(',', '.')),
                stockQuantity: int.parse(stockCtrl.text.trim()),
                updatedAt: DateTime.now(),
              );
              await _db.addProduct(product);
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${product.name} ajouté à l\'inventaire')),
              );
            } catch (e) {
              setDialogState(() => isSaving = false);
              if (!dialogContext.mounted) return;
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text("Échec de l'ajout : $e")),
              );
            }
          }

          return AlertDialog(
            title: const Text('Nouveau Produit'),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                    TextFormField(
                      controller: priceCtrl,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: const InputDecoration(labelText: 'Prix (FCFA)'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final value = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                        if (value == null || value <= 0) return 'Prix invalide';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: stockCtrl,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: const InputDecoration(labelText: 'Quantité initiale'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final value = int.tryParse((v ?? '').trim());
                        if (value == null || value < 0) return 'Quantité invalide';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: isSaving ? null : submit,
                child: isSaving
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Ajouter'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Stocks'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddProductDialog,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter un produit'),
      ),
      body: StreamBuilder<List<Product>>(
        stream: _db.streamProducts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final products = (snapshot.data ?? []).where((p) => p.name.toLowerCase().contains(_search.toLowerCase())).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  style: const TextStyle(color: AppTheme.textPrimary),
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(hintText: 'Rechercher un produit...', prefixIcon: Icon(Icons.search)),
                ),
              ),
              Expanded(
                child: products.isEmpty
                    ? const Center(child: Text('Aucun produit trouvé', style: TextStyle(color: AppTheme.textMuted)))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return ProductCard(
                            product: product,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle, color: AppTheme.danger),
                                  onPressed: product.stockQuantity > 0 ? () => _adjustLocalStock(product, -1) : null,
                                ),
                                Text('${product.stockQuantity}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle, color: AppTheme.success),
                                  onPressed: () => _adjustLocalStock(product, 1),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}