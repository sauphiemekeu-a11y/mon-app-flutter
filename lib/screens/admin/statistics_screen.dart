import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../services/database_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stat_card.dart';

class StatisticsScreen extends StatelessWidget {
  final String? employeeId; // Optionnel : passer l'ID d'un employé spécifique si besoin

  const StatisticsScreen({super.key, this.employeeId});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService();

    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: StreamBuilder<List<Order>>(
        stream: db.streamAllOrders(),
        builder: (context, orderSnap) {
          return StreamBuilder<List<Product>>(
            stream: db.streamProducts(),
            builder: (context, productSnap) {
              // 1. Gestion des états de chargement et d'erreur
              if (!orderSnap.hasData || !productSnap.hasData) {
                if (orderSnap.hasError || productSnap.hasError) {
                  return Center(
                    child: Text(
                      'Erreur : ${orderSnap.error ?? productSnap.error}',
                      style: const TextStyle(color: AppTheme.danger),
                    ),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              }

              final orders = orderSnap.data ?? [];
              final products = productSnap.data ?? [];

              // 2. Calculs statistiques principaux
              final validOrders = orders.where((o) => o.status != OrderStatus.annulee).toList();
              final revenue = validOrders.fold<double>(0, (sum, o) => sum + o.total);
              final deliveredOrders = orders.where((o) => o.status == OrderStatus.livree).toList();
              final deliveredCount = deliveredOrders.length;
              final stockValue = products.fold<double>(0, (sum, p) => sum + (p.price * p.stockQuantity));

              // 3. Agrégation du Top 5 des produits EFFECTIVEMENT VENDUS
              // Filtre sur les commandes livrées/confirmées
              List<Order> soldOrders = deliveredOrders;

              // Remarque : Si vous avez un champ 'employeeId' ou 'createdBy' dans le modèle Order,
              // vous pouvez filtrer par employé ainsi :
              /*
              if (employeeId != null) {
                soldOrders = soldOrders.where((o) => o.employeeId == employeeId).toList();
              }
              */

              final Map<String, int> soldQty = {};
              for (final o in soldOrders) {
                for (final item in o.items) {
                  final name = item.productName.trim().isNotEmpty ? item.productName : 'Produit';
                  soldQty[name] = (soldQty[name] ?? 0) + item.quantity;
                }
              }

              final topProducts = soldQty.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final top5 = topProducts.take(5).toList();

              // 4. Répartition des commandes par statut
              final Map<OrderStatus, int> statusCounts = {};
              for (final o in orders) {
                statusCounts[o.status] = (statusCounts[o.status] ?? 0) + 1;
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // --- Cartes d'indicateurs (KPIs) ---
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.25,
                    children: [
                      StatCard(
                        label: 'Chiffre d\'affaires',
                        value: '${revenue.toStringAsFixed(0)} F',
                        icon: Icons.payments_outlined,
                        color: AppTheme.success,
                      ),
                      StatCard(
                        label: 'Commandes totales',
                        value: '${orders.length}',
                        icon: Icons.receipt_long_outlined,
                        color: AppTheme.info,
                      ),
                      StatCard(
                        label: 'Ventes livrées',
                        value: '$deliveredCount',
                        icon: Icons.local_shipping_outlined,
                        color: AppTheme.primary,
                      ),
                      StatCard(
                        label: 'Valeur du stock',
                        value: '${stockValue.toStringAsFixed(0)} F',
                        icon: Icons.inventory_2_outlined,
                        color: AppTheme.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // --- Graphique : Répartition des commandes ---
                  const Text(
                    'Répartition des commandes',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    height: 220,
                    child: statusCounts.isEmpty
                        ? const Center(
                            child: Text(
                              'Aucune donnée',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: PieChart(
                                  PieChartData(
                                    sectionsSpace: 2,
                                    centerSpaceRadius: 36,
                                    sections: statusCounts.entries.map((e) {
                                      final color = AppTheme.statusColor(e.key.name);
                                      return PieChartSectionData(
                                        value: e.value.toDouble(),
                                        color: color,
                                        title: '${e.value}',
                                        radius: 46,
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: statusCounts.entries.map((e) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 3),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: AppTheme.statusColor(e.key.name),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              e.key.label,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),

                  // --- Graphique : Top 5 des produits vendus ---
                  const Text(
                    'Top 5 des produits vendus',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    height: 250,
                    child: top5.isEmpty
                        ? const Center(
                            child: Text(
                              'Aucune vente enregistrée pour le moment',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          )
                        : BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              barTouchData: BarTouchData(
                                enabled: true,
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                    final item = top5[groupIndex];
                                    return BarTooltipItem(
                                      '${item.key}\n${item.value} vendu(s)',
                                      const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              titlesData: FlTitlesData(
                                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 32,
                                    getTitlesWidget: (value, meta) {
                                      final idx = value.toInt();
                                      if (idx < 0 || idx >= top5.length) return const SizedBox();
                                      final name = top5[idx].key;
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          name.length > 8 ? '${name.substring(0, 8)}…' : name,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: List.generate(top5.length, (i) {
                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: top5[i].value.toDouble(),
                                      color: AppTheme.primary,
                                      width: 22,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                ],
              );
            },
          );
        },
      ),
    );
  }
}