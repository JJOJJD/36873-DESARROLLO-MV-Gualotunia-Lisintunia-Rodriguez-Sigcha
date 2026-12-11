import 'package:cloud_firestore/cloud_firestore.dart';

class OrderStatus {
  static const String pending = 'Pendiente';
  static const String shipped = 'Enviado';
  static const String delivered = 'Entregado';

  static const List<String> all = [pending, shipped, delivered];
}

class OrderItem {
  const OrderItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    this.imageUrl,
    this.imageBase64,
  });

  final String productId;
  final String productName;
  final double price;
  final int quantity;
  final String? imageUrl;
  final String? imageBase64;

  double get subtotal => price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'price': price,
      'quantity': quantity,
      'imageUrl': imageUrl,
      'imageBase64': imageBase64,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: (map['productId'] ?? '').toString(),
      productName: (map['productName'] ?? '').toString(),
      price: (map['price'] is num) ? (map['price'] as num).toDouble() : 0.0,
      quantity: (map['quantity'] is num) ? (map['quantity'] as num).toInt() : 1,
      imageUrl: map['imageUrl']?.toString(),
      imageBase64: map['imageBase64']?.toString(),
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryNote,
    required this.items,
    required this.total,
    required this.totalItems,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String customerName;
  final String customerPhone;
  final String deliveryNote;
  final List<OrderItem> items;
  final double total;
  final int totalItems;
  final String status;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'customerName': customerName,
      'customerPhone': customerPhone,
      'deliveryNote': deliveryNote,
      'items': items.map((e) => e.toMap()).toList(),
      'total': total,
      'totalItems': totalItems,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory OrderModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawItems = data['items'] as List<dynamic>? ?? [];
    final rawCreated = data['createdAt'];

    return OrderModel(
      id: doc.id,
      customerName: (data['customerName'] ?? 'Cliente').toString(),
      customerPhone: (data['customerPhone'] ?? '').toString(),
      deliveryNote: (data['deliveryNote'] ?? '').toString(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(OrderItem.fromMap)
          .toList(),
      total: (data['total'] is num) ? (data['total'] as num).toDouble() : 0.0,
      totalItems:
          (data['totalItems'] is num) ? (data['totalItems'] as num).toInt() : 0,
      status: (data['status'] ?? OrderStatus.pending).toString(),
      createdAt: rawCreated is Timestamp ? rawCreated.toDate() : DateTime.now(),
    );
  }
}
