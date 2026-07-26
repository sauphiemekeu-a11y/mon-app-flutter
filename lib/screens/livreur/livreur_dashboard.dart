import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart'; // <-- Import pour les appels téléphoniques
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/stat_card.dart';

const double _livraisonFee = 500;

class LivreurDashboard extends StatelessWidget {
  const LivreurDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final db = DatabaseService();
    final uid = auth.currentUser?.id ?? '';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mes livraisons'),
          actions: [
            IconButton(
              tooltip: 'Se déconnecter',
              icon: const Icon(Icons.logout),
              onPressed: () => context.read<AuthService>().logout(),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Disponibles'),
              Tab(text: 'En cours'),
              Tab(text: 'Historique'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _UnassignedOrdersList(db: db, livreurId: uid),
            _MyOrdersList(db: db, livreurId: uid, onlyActive: true),
            _HistoryTab(db: db, livreurId: uid),
          ],
        ),
      ),
    );
  }
}

// ---> FONCTION POUR LANCER L'APPEL TÉLÉPHONIQUE <---
Future<void> _callClient(BuildContext context, String? phone) async {
  if (phone == null || phone.trim().isEmpty || phone == 'Non renseigné') {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aucun numéro de téléphone disponible pour ce client')),
    );
    return;
  }
  
  final Uri launchUri = Uri(
    scheme: 'tel',
    path: phone.trim(),
  );
  
  try {
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d\'appeler le $phone')),
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur lors de l\'appel : $e')),
    );
  }
}

class _UnassignedOrdersList extends StatefulWidget {
  final DatabaseService db;
  final String livreurId;

  const _UnassignedOrdersList({required this.db, required this.livreurId});

  @override
  State<_UnassignedOrdersList> createState() => _UnassignedOrdersListState();
}

class _UnassignedOrdersListState extends State<_UnassignedOrdersList> {
  String? _claimingOrderId;

  Future<void> _claim(Order order) async {
    setState(() => _claimingOrderId = order.id);
    try {
      await widget.db.assignLivreur(order.id, widget.livreurId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Commande #${order.id.substring(0, 6)} prise en charge')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible de prendre cette commande : $e")),
      );
    } finally {
      if (mounted) setState(() => _claimingOrderId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Order>>(
      stream: widget.db.streamUnassignedOrders(),
      builder: (context, snapshot) {
        final orders = snapshot.data ?? [];
        if (orders.isEmpty) {
          return const Center(
            child: Text('Aucune commande disponible pour le moment', style: TextStyle(color: AppTheme.textMuted)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, i) {
            final order = orders[i];
            final isClaiming = _claimingOrderId == order.id;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Commande #${order.id.length >= 6 ? order.id.substring(0, 6).toUpperCase() : order.id.toUpperCase()}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                        Text('${order.total.toStringAsFixed(0)} FCFA',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary, fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 18, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(order.deliveryAddress, style: const TextStyle(color: AppTheme.textMuted)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined, size: 18, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Text(order.clientPhone ?? 'Téléphone non spécifié', 
                            style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${order.totalItemsCount} article(s)', style: const TextStyle(color: AppTheme.textMuted)),
                        Row(
                          children: [
                            // BOUTON APPELER
                            IconButton(
                              onPressed: () => _callClient(context, order.clientPhone),
                              icon: const Icon(Icons.phone, color: AppTheme.success),
                              tooltip: 'Appeler le client',
                              style: IconButton.styleFrom(
                                backgroundColor: AppTheme.success.withValues(alpha: 0.1),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // BOUTON PRENDRE LA COMMANDE
                            ElevatedButton(
                              onPressed: isClaiming ? null : () => _claim(order),
                              child: isClaiming
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Prendre'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MyOrdersList extends StatelessWidget {
  final DatabaseService db;
  final String livreurId;
  final bool onlyActive;

  const _MyOrdersList({required this.db, required this.livreurId, this.onlyActive = false});

  Future<void> _markDelivered(BuildContext context, Order order) async {
    try {
      await db.updateOrderStatus(order.id, OrderStatus.livree);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Commande #${order.id.length >= 6 ? order.id.substring(0, 6) : order.id}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Order>>(
      stream: db.streamLivreurOrders(livreurId),
      builder: (context, snapshot) {
        var orders = snapshot.data ?? [];
        if (onlyActive) {
          orders = orders.where((o) => o.status != OrderStatus.livree && o.status != OrderStatus.annulee).toList();
        }
        if (orders.isEmpty) {
          return const Center(
            child: Text("Rien à afficher ici pour l'instant", style: TextStyle(color: AppTheme.textMuted)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, i) {
            final order = orders[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Commande #${order.id.length >= 6 ? order.id.substring(0, 6).toUpperCase() : order.id.toUpperCase()}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                        ),
                        StatusBadge(status: order.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 18, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(order.deliveryAddress, style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined, size: 18, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Text(order.clientPhone ?? 'Non renseigné', 
                            style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // BOUTON APPELER LE CLIENT
                        ElevatedButton.icon(
                          onPressed: () => _callClient(context, order.clientPhone),
                          icon: const Icon(Icons.phone, size: 18, color: Colors.white),
                          label: const Text('Appeler', style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                        ),
                        
                        // BOUTON MARQUER LIVRÉE
                        if (order.status != OrderStatus.livree)
                          TextButton.icon(
                            onPressed: () => _markDelivered(context, order),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Marquer livrée'),
                          )
                        else
                          const Icon(Icons.check_circle, color: AppTheme.success, size: 28),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  final DatabaseService db;
  final String livreurId;

  const _HistoryTab({required this.db, required this.livreurId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Order>>(
      stream: db.streamLivreurOrders(livreurId),
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final delivered = all.where((o) => o.status == OrderStatus.livree).toList();
        final earnings = delivered.length * _livraisonFee;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Livraisons terminées',
                    value: '${delivered.length}',
                    icon: Icons.local_shipping_outlined,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Gains estimés',
                    value: '${earnings.toStringAsFixed(0)} F',
                    icon: Icons.savings_outlined,
                    color: AppTheme.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (delivered.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(
                  child: Text('Aucune livraison terminée pour le moment', style: TextStyle(color: AppTheme.textMuted)),
                ),
              )
            else
              ...delivered.map(
                (order) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: AppTheme.success),
                    title: Text('Commande #${order.id.length >= 6 ? order.id.substring(0, 6).toUpperCase() : order.id.toUpperCase()}', style: const TextStyle(color: AppTheme.textPrimary)),
                    subtitle: Text(
                      '${order.deliveryAddress}\nTél: ${order.clientPhone ?? "N/A"}', 
                      style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                    ),
                    isThreeLine: true,
                    trailing: Text('+${_livraisonFee.toStringAsFixed(0)} F',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.success)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
} 