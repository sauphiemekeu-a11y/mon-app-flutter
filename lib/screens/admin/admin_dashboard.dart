import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/product.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';
import 'manage_stock_screen.dart';
import 'manage_users_screen.dart';
import 'orders_management_screen.dart';
import 'statistics_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final db = DatabaseService();
    final firstName = auth.currentUser?.fullName.split(' ').first ?? '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 130,
            pinned: true,
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Text('Bonjour, $firstName 👋',
                  style: const TextStyle(fontSize: 17, color: Colors.white, fontWeight: FontWeight.w700)),
              background: Container(decoration: AppTheme.gradientHeader),
            ),
            actions: [
              IconButton(
                tooltip: 'Se déconnecter',
                icon: const Icon(Icons.logout),
                onPressed: () => context.read<AuthService>().logout(),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                StreamBuilder<List<Product>>(
                  stream: db.streamProducts(),
                  builder: (context, productSnap) {
                    return StreamBuilder<List<Order>>(
                      stream: db.streamAllOrders(),
                      builder: (context, orderSnap) {
                        final products = productSnap.data ?? [];
                        final orders = orderSnap.data ?? [];
                        final lowStock = products.where((p) => p.isLowStock).length;
                        final pending = orders.where((o) =>
                            o.status == OrderStatus.enAttente || o.status == OrderStatus.confirmee).length;
                        final revenue = orders
                            .where((o) => o.status != OrderStatus.annulee)
                            .fold<double>(0, (sum, o) => sum + o.total);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (lowStock > 0)
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Material(
                                  color: AppTheme.warning.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => Navigator.push(context,
                                        MaterialPageRoute(builder: (_) => const ManageStockScreen())),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: AppTheme.warning.withOpacity(0.35)),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.warning_amber_rounded, color: AppTheme.warning),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              '$lowStock produit(s) en stock faible — pense à réapprovisionner',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textPrimary),
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right, color: AppTheme.textMuted),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.25,
                              children: [
                                StatCard(
                                  label: "Chiffre d'affaires",
                                  value: '${revenue.toStringAsFixed(0)} F',
                                  icon: Icons.payments_outlined,
                                  color: AppTheme.success,
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => const StatisticsScreen())),
                                ),
                                StatCard(
                                  label: 'Commandes en attente',
                                  value: '$pending',
                                  icon: Icons.pending_actions_outlined,
                                  color: AppTheme.info,
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => const OrdersManagementScreen())),
                                ),
                                StatCard(
                                  label: 'Produits en stock',
                                  value: '${products.length}',
                                  icon: Icons.inventory_2_outlined,
                                  color: AppTheme.primary,
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => const ManageStockScreen())),
                                ),
                                StatCard(
                                  label: 'Stock faible',
                                  value: '$lowStock',
                                  icon: Icons.warning_amber_rounded,
                                  color: AppTheme.warning,
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => const ManageStockScreen())),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Text('Gestion',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppTheme.textPrimary)),
                const SizedBox(height: 12),
                _MenuTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Gérer le stock',
                  subtitle: 'Ajouter, modifier ou retirer des produits',
                  color: AppTheme.primary,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageStockScreen())),
                ),
                _MenuTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Commandes',
                  subtitle: 'Suivre et mettre à jour les commandes clients',
                  color: AppTheme.info,
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersManagementScreen())),
                ),
                _MenuTile(
                  icon: Icons.people_outline,
                  label: 'Utilisateurs & rôles',
                  subtitle: 'Gérer les comptes employés, livreurs, clients',
                  color: AppTheme.secondary,
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageUsersScreen())),
                ),
                _MenuTile(
                  icon: Icons.bar_chart_rounded,
                  label: 'Statistiques',
                  subtitle: "Chiffre d'affaires, ventes, tendances",
                  color: AppTheme.info,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatisticsScreen())),
                ),
                const SizedBox(height: 12),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.16), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color),
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
        trailing: const Icon(Icons.chevron_right, color: AppTheme.textMuted),
      ),
    );
  }
}
