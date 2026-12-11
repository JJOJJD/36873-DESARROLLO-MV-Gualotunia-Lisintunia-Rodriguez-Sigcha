import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cart_item.dart';
import '../models/order_model.dart';
import '../models/product.dart';

class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _productsRef =>
      _db.collection('products');

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _db.collection('orders');

  void enablePersistence() {
    _db.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  Stream<List<Product>> watchProducts() {
    return _productsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Product.fromFirestore).toList());
  }

  Future<void> addProduct(Product product) async {
    await _productsRef.add(product.toMap());
  }

  Future<void> updateProduct(Product product) async {
    await _productsRef.doc(product.id).update(product.toMap());
  }

  Future<void> deleteProduct(String productId) async {
    await _productsRef.doc(productId).delete();
  }

  Stream<List<OrderModel>> watchOrders() {
    return _ordersRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(OrderModel.fromFirestore).toList());
  }

  Future<String> createOrder({
    required String customerName,
    required String customerPhone,
    required String deliveryNote,
    required List<CartItem> items,
  }) async {
    if (items.isEmpty) {
      throw Exception('El carrito está vacío.');
    }

    final newOrderRef = _ordersRef.doc();

    await _db.runTransaction((transaction) async {
      final productRefs =
          items.map((item) => _productsRef.doc(item.productId)).toList();
      final snapshots = <DocumentSnapshot<Map<String, dynamic>>>[];

      for (final ref in productRefs) {
        snapshots.add(await transaction.get(ref));
      }

      double total = 0;
      int totalItems = 0;
      final orderItems = <OrderItem>[];

      for (int i = 0; i < items.length; i++) {
        final cartItem = items[i];
        final snap = snapshots[i];
        if (!snap.exists) {
          throw Exception('El producto "${cartItem.name}" ya no existe.');
        }

        final data = snap.data()!;
        final currentStock =
            (data['stock'] is num) ? (data['stock'] as num).toInt() : 0;
        final currentPrice =
            (data['price'] is num) ? (data['price'] as num).toDouble() : cartItem.price;
        final currentName = (data['name'] ?? cartItem.name).toString();

        if (currentStock < cartItem.quantity) {
          throw Exception(
            'Stock insuficiente para "$currentName" (disponible: $currentStock).',
          );
        }

        transaction.update(productRefs[i], {
          'stock': currentStock - cartItem.quantity,
        });

        total += currentPrice * cartItem.quantity;
        totalItems += cartItem.quantity;
        orderItems.add(
          OrderItem(
            productId: cartItem.productId,
            productName: currentName,
            price: currentPrice,
            quantity: cartItem.quantity,
            imageUrl: data['imageUrl']?.toString() ?? cartItem.imageUrl,
            imageBase64: data['imageBase64']?.toString() ?? cartItem.imageBase64,
          ),
        );
      }

      final order = OrderModel(
        id: newOrderRef.id,
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        deliveryNote: deliveryNote.trim(),
        items: orderItems,
        total: total,
        totalItems: totalItems,
        status: OrderStatus.pending,
        createdAt: DateTime.now(),
      );

      transaction.set(newOrderRef, order.toMap());
    });

    return newOrderRef.id;
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await _ordersRef.doc(orderId).update({'status': newStatus});
  }

  Future<int> seedDemoProducts() async {
    final existing = await _productsRef.limit(1).get();
    if (existing.docs.isNotEmpty) return 0;

    final now = DateTime.now();
    final demos = [
      Product(
        id: '',
        name: 'Audífonos Bluetooth TWS Pro',
        description:
            'Cancelación activa de ruido, estuche de carga USB-C y hasta 24h de batería.',
        price: 34.99,
        stock: 15,
        category: 'Audífonos',
        createdAt: now,
      ),
      Product(
        id: '',
        name: 'Estuche Antigolpes MagSafe',
        description:
            'Funda transparente reforzada en esquinas con anillo magnético compatible.',
        price: 14.50,
        stock: 25,
        category: 'Estuches',
        createdAt: now.subtract(const Duration(minutes: 1)),
      ),
      Product(
        id: '',
        name: 'Cargador Rápido GaN 35W',
        description:
            'Doble puerto USB-C Power Delivery, compacto y protegido contra sobrecarga.',
        price: 22.00,
        stock: 12,
        category: 'Cargadores',
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
      Product(
        id: '',
        name: 'Cable USB-C Trenzado 2m',
        description:
            'Nylon de alta resistencia, soporta carga rápida de hasta 100W y datos.',
        price: 8.99,
        stock: 40,
        category: 'Cables',
        createdAt: now.subtract(const Duration(minutes: 3)),
      ),
      Product(
        id: '',
        name: 'Vidrio Templado 9H Full Cover',
        description:
            'Protección antirayaduras con kit de instalación sin burbujas.',
        price: 6.50,
        stock: 30,
        category: 'Protectores',
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      Product(
        id: '',
        name: 'Soporte Magnético para Auto',
        description:
            'Rotación 360 grados para rejilla de ventilación con imán de neodimio.',
        price: 12.75,
        stock: 18,
        category: 'Soportes',
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
    ];

    final batch = _db.batch();
    for (final p in demos) {
      batch.set(_productsRef.doc(), p.toMap());
    }
    await batch.commit();
    return demos.length;
  }
}
