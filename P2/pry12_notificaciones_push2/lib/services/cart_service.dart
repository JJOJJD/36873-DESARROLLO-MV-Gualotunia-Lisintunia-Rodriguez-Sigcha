import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';
import '../models/product.dart';

class CartService extends ChangeNotifier {
  CartService._();
  static final CartService instance = CartService._();

  static const String _cartKey = 'cart_items_v1';
  static const String _myOrdersKey = 'my_order_ids_v1';
  static const String _customerNameKey = 'customer_name_v1';
  static const String _customerPhoneKey = 'customer_phone_v1';
  static const String _appModeKey = 'app_mode_v1';

  final List<CartItem> _items = [];
  List<String> _myOrderIds = [];
  String _savedCustomerName = '';
  String _savedCustomerPhone = '';
  bool _isAdminMode = false;
  bool _loaded = false;

  List<CartItem> get items => List.unmodifiable(_items);
  List<String> get myOrderIds => List.unmodifiable(_myOrderIds);
  String get savedCustomerName => _savedCustomerName;
  String get savedCustomerPhone => _savedCustomerPhone;
  bool get isAdminMode => _isAdminMode;
  bool get isLoaded => _loaded;

  int get totalCount => _items.fold(0, (sum, item) => sum + item.quantity);
  double get totalAmount =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();

    final rawCart = prefs.getString(_cartKey);
    if (rawCart != null && rawCart.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCart) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(CartItem.fromJson),
          );
      } catch (_) {
        _items.clear();
      }
    }

    _myOrderIds = prefs.getStringList(_myOrdersKey) ?? [];
    _savedCustomerName = prefs.getString(_customerNameKey) ?? '';
    _savedCustomerPhone = prefs.getString(_customerPhoneKey) ?? '';
    _isAdminMode = prefs.getString(_appModeKey) == 'admin';
    _loaded = true;
    notifyListeners();
  }

  Future<void> setAdminMode(bool isAdmin) async {
    _isAdminMode = isAdmin;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_appModeKey, isAdmin ? 'admin' : 'client');
  }

  int getQuantity(String productId) {
    final index = _items.indexWhere((e) => e.productId == productId);
    if (index == -1) return 0;
    return _items[index].quantity;
  }

  Future<bool> addToCart(Product product, {int quantity = 1}) async {
    if (product.stock <= 0) return false;
    final index = _items.indexWhere((e) => e.productId == product.id);
    if (index == -1) {
      final clamped = quantity.clamp(1, product.stock);
      _items.add(CartItem.fromProduct(product, quantity: clamped));
    } else {
      final current = _items[index];
      final nextQty = current.quantity + quantity;
      if (nextQty > product.stock) {
        return false;
      }
      _items[index] = current.copyWith(
        quantity: nextQty,
        maxStock: product.stock,
        price: product.price,
        name: product.name,
        imageUrl: product.imageUrl,
        imageBase64: product.imageBase64,
      );
    }
    notifyListeners();
    await _persistCart();
    return true;
  }

  Future<void> updateQuantity(String productId, int newQuantity) async {
    final index = _items.indexWhere((e) => e.productId == productId);
    if (index == -1) return;

    if (newQuantity <= 0) {
      _items.removeAt(index);
    } else {
      final maxStock = _items[index].maxStock;
      final clamped = newQuantity > maxStock ? maxStock : newQuantity;
      _items[index] = _items[index].copyWith(quantity: clamped);
    }
    notifyListeners();
    await _persistCart();
  }

  Future<void> removeItem(String productId) async {
    _items.removeWhere((e) => e.productId == productId);
    notifyListeners();
    await _persistCart();
  }

  Future<void> clearCart() async {
    _items.clear();
    notifyListeners();
    await _persistCart();
  }

  Future<void> saveOrderRecord({
    required String orderId,
    required String customerName,
    required String customerPhone,
  }) async {
    _savedCustomerName = customerName.trim();
    _savedCustomerPhone = customerPhone.trim();
    _myOrderIds = [orderId, ..._myOrderIds];
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customerNameKey, _savedCustomerName);
    await prefs.setString(_customerPhoneKey, _savedCustomerPhone);
    await prefs.setStringList(_myOrdersKey, _myOrderIds);
  }

  Future<void> _persistCart() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_cartKey, encoded);
  }
}
