import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  // Ordre des statuts pour la timeline
  static const List<OrderStatus> _timeline = [
    OrderStatus.confirmee,
    OrderStatus.enPreparation,
    OrderStatus.enLivraison,
    OrderStatus.livree,
  ];

  // Définir une icône dynamique selon le statut
  IconData _getStatusIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.livree:
        return Icons.check_circle;
      case OrderStatus.enLivraison:
        return Icons.local_shipping;
      case OrderStatus.enPreparation:
        return Icons.inventory_2;
      case OrderStatus.annulee:
        return Icons.cancel;
      default:
        return Icons.access_time_filled;
    }
  }

  // Formatage basique de la date (ex: 12/02/2024)
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final db = DatabaseService();

    return Scaffold(
      appBar: AppBar(title: const Text('Mes commandes')),
      body: StreamBuilder<List<Order>>(
        stream: db.streamClientOrders(auth.currentUser?.id ?? ''),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data ?? [];
          
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 64, color: AppTheme.textMuted.withOpacity(0.6)),
                  const SizedBox(height: 16),
                  const Text('Aucune commande pour le moment', style: TextStyle(color: AppTheme.textMuted, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, i) {
              final order = orders[i];
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12), // Issu du Code 2
                child: ExpansionTile(
                  iconColor: AppTheme.primary,
                  collapsedIconColor: AppTheme.textMuted,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  
                  // Icône principale (Issue du Code 2, mais dynamique)
                  leading: Icon(_getStatusIcon(order.status), color: AppTheme.primary, size: 32),
                  
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Commande #${order.id.length >= 6 ? order.id.substring(0, 6).toUpperCase() : order.id.toUpperCase()}',
                         style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                            ),
                      StatusBadge(status: order.status), // Issu du Code 1
                    ],
                  ),
                  
                  // Sous-titre combiné (Date + Articles + Prix)
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${_formatDate(order.createdAt)}  ·  ${order.totalItemsCount} article(s)   ·  ${order.total.toStringAsFixed(0)} FCFA',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ),
                  
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          // Timeline (Issue du Code 1)
                          if (order.status != OrderStatus.annulee) _Timeline(currentStatus: order.status),
                          const SizedBox(height: 12),
                          const Divider(),
                          
                          // Liste des produits (Issue du Code 2 avec l'utilisation de ListTile)
                          ...order.items.map(
                            (item) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text(
                                '${item.quantity}x ${item.productName}',
                                style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
                              ),
                              trailing: Text(
                                '${item.total.toStringAsFixed(0)} FCFA',
                                style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// Composant de Timeline préservé du Code 1
class _Timeline extends StatelessWidget {
  final OrderStatus currentStatus;
  const _Timeline({required this.currentStatus});

  @override
  Widget build(BuildContext context) {
    final steps = OrdersScreen._timeline;
    final currentIndex = steps.indexOf(currentStatus);

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final passed = (i ~/ 2) < currentIndex;
          return Expanded(
            child: Container(height: 2, color: passed ? AppTheme.primary : AppTheme.border),
          );
        }
        final stepIndex = i ~/ 2;
        final done = stepIndex <= currentIndex;
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: done ? AppTheme.primary : AppTheme.border,
            shape: BoxShape.circle,
          ),
          child: done ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
        );
      }),
    );
  }
}