import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../models/product.dart';
import '../../services/firestore_service.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/product_image.dart';

class AdminSalesTab extends StatefulWidget {
  const AdminSalesTab({super.key});

  @override
  State<AdminSalesTab> createState() => _AdminSalesTabState();
}

class _AdminSalesTabState extends State<AdminSalesTab> {
  bool _showProductBreakdown = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<OrderModel>>(
      stream: FirestoreService.instance.watchOrders(),
      builder: (context, orderSnap) {
        if (orderSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final orders = orderSnap.data ?? [];
        final totalRevenue =
            orders.fold<double>(0, (sum, o) => sum + o.total);
        final totalUnits =
            orders.fold<int>(0, (sum, o) => sum + o.totalItems);

        final productStats = <String, _SoldProductStat>{};
        for (final order in orders) {
          for (final item in order.items) {
            final existing = productStats[item.productId];
            if (existing == null) {
              productStats[item.productId] = _SoldProductStat(
                name: item.productName,
                units: item.quantity,
                revenue: item.subtotal,
                imageUrl: item.imageUrl,
                imageBase64: item.imageBase64,
              );
            } else {
              productStats[item.productId] = existing.add(
                item.quantity,
                item.subtotal,
              );
            }
          }
        }
        final topProducts = productStats.values.toList()
          ..sort((a, b) => b.units.compareTo(a.units));

        return StreamBuilder<List<Product>>(
          stream: FirestoreService.instance.watchProducts(),
          builder: (context, prodSnap) {
            final products = prodSnap.data ?? [];
            final lowStockCount = products.where((p) => p.stock <= 5).length;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.75,
                  children: [
                    _KpiCard(
                      title: 'Total Vendido',
                      value: AppFormatters.price(totalRevenue),
                      icon: Icons.attach_money_rounded,
                      color: Colors.green,
                    ),
                    _KpiCard(
                      title: 'Pedidos',
                      value: '${orders.length}',
                      icon: Icons.receipt_long_rounded,
                      color: Colors.indigo,
                    ),
                    _KpiCard(
                      title: 'Unidades Vendidas',
                      value: '$totalUnits',
                      icon: Icons.shopping_bag_rounded,
                      color: Colors.deepOrange,
                    ),
                    _KpiCard(
                      title: 'Stock Bajo (≤5)',
                      value: '$lowStockCount',
                      icon: Icons.warning_amber_rounded,
                      color: Colors.amber.shade800,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.list_alt_rounded),
                      label: Text('Pedidos'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.bar_chart_rounded),
                      label: Text('Por Producto'),
                    ),
                  ],
                  selected: {_showProductBreakdown},
                  onSelectionChanged: (val) =>
                      setState(() => _showProductBreakdown = val.first),
                ),
                const SizedBox(height: 14),
                if (_showProductBreakdown) ...[
                  if (topProducts.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Aún no hay productos vendidos.'),
                      ),
                    )
                  else
                    ...topProducts.map(
                      (stat) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: SizedBox(
                            width: 48,
                            height: 48,
                            child: ProductImage(
                              category: 'Otros',
                              imageBase64: stat.imageBase64,
                              imageUrl: stat.imageUrl,
                              borderRadius: 8,
                              iconSize: 22,
                            ),
                          ),
                          title: Text(
                            stat.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text('${stat.units} unidades vendidas'),
                          trailing: Text(
                            AppFormatters.price(stat.revenue),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ] else ...[
                  if (orders.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Aún no se han registrado ventas.'),
                      ),
                    )
                  else
                    ...orders.map((order) => _AdminOrderCard(order: order)),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pedido #${order.id.substring(0, 6).toUpperCase()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${order.customerName} • ${order.customerPhone}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                DropdownButton<String>(
                  value: OrderStatus.all.contains(order.status)
                      ? order.status
                      : OrderStatus.pending,
                  underline: const SizedBox.shrink(),
                  items: OrderStatus.all
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (newStatus) async {
                    if (newStatus == null || newStatus == order.status) return;
                    await FirestoreService.instance
                        .updateOrderStatus(order.id, newStatus);
                    await NotificationService.instance.showLocalNotification(
                      title: 'Estado de pedido actualizado',
                      body:
                          'El pedido #${order.id.substring(0, 6).toUpperCase()} ahora está: $newStatus.',
                    );
                  },
                ),
              ],
            ),
            if (order.deliveryNote.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Nota: ${order.deliveryNote}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              AppFormatters.dateTime(order.createdAt),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const Divider(height: 16),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: ProductImage(
                        category: 'Otros',
                        imageBase64: item.imageBase64,
                        imageUrl: item.imageUrl,
                        borderRadius: 6,
                        iconSize: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${item.quantity}x ${item.productName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(AppFormatters.price(item.subtotal)),
                  ],
                ),
              ),
            ),
            const Divider(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${order.totalItems} uds.'),
                Text(
                  'Total: ${AppFormatters.price(order.total)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoldProductStat {
  const _SoldProductStat({
    required this.name,
    required this.units,
    required this.revenue,
    this.imageUrl,
    this.imageBase64,
  });

  final String name;
  final int units;
  final double revenue;
  final String? imageUrl;
  final String? imageBase64;

  _SoldProductStat add(int extraUnits, double extraRevenue) {
    return _SoldProductStat(
      name: name,
      units: units + extraUnits,
      revenue: revenue + extraRevenue,
      imageUrl: imageUrl,
      imageBase64: imageBase64,
    );
  }
}
