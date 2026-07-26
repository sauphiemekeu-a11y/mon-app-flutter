import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/database_service.dart';
import '../../widgets/status_badge.dart';
import '../../theme/app_theme.dart';

class OrdersManagementScreen extends StatefulWidget {
  const OrdersManagementScreen({super.key});

  @override
  State<OrdersManagementScreen> createState() => _OrdersManagementScreenState();
}

class _OrdersManagementScreenState extends State<OrdersManagementScreen> {
  final _db = DatabaseService();
  OrderStatus? _filter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commandes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _filterChip(null, 'Toutes'),
                  ...OrderStatus.values.map((s) => _filterChip(s, s.label)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Order>>(
              stream: _db.streamAllOrders(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: AppTheme.danger)),
                  );
                }
                var orders = snapshot.data ?? [];
                if (_filter != null) {
                  orders = orders.where((o) => o.status == _filter).toList();
                }
                if (orders.isEmpty) {
                  return const Center(
                    child: Text('Aucune commande dans cette catégorie', style: TextStyle(color: AppTheme.textMuted)),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: orders.length,
                  itemBuilder: (context, i) => _OrderTile(order: orders[i], db: _db),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(OrderStatus? status, String label) {
    final selected = _filter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = status),
      ),
    );
  }
}

class _OrderTile extends StatefulWidget {
  final Order order;
  final DatabaseService db;

  const _OrderTile({required this.order, required this.db});

  @override
  State<_OrderTile> createState() => _OrderTileState();
}

class _OrderTileState extends State<_OrderTile> {
  bool _isUpdating = false;

  Future<void> _updateStatus(OrderStatus status) async {
    setState(() => _isUpdating = true);
    try {
      await widget.db.updateOrderStatus(widget.order.id, status);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de la mise à jour du statut : $e')),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return Card(
      child: ExpansionTile(
        iconColor: AppTheme.primary,
        collapsedIconColor: AppTheme.textMuted,
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Row(
          children: [
            Expanded(
              child: Text(
                'Commande #${order.id.length >= 6 ? order.id.substring(0, 6).toUpperCase() : order.id.toUpperCase()}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            StatusBadge(status: order.status),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${order.totalItemsCount} article(s) · ${order.total.toStringAsFixed(0)} FCFA',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${item.quantity}x ${item.productName}', style: const TextStyle(color: AppTheme.textPrimary)),
                        Text('${item.total.toStringAsFixed(0)} FCFA', style: const TextStyle(color: AppTheme.textMuted)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(order.deliveryAddress,
                          style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<OrderStatus>(
                      value: order.status,
                      dropdownColor: AppTheme.surfaceElevated,
                      underline: const SizedBox(),
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13.5),
                      items: OrderStatus.values
                          .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                          .toList(),
                      onChanged: _isUpdating ? null : (s) => s != null ? _updateStatus(s) : null,
                    ),
                    if (_isUpdating)
                      const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
