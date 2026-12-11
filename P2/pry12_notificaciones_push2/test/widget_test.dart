import 'package:flutter_test/flutter_test.dart';
import 'package:pry12_notificaciones_push2/models/product.dart';
import 'package:pry12_notificaciones_push2/services/cart_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CartService adds, updates and persists items', () async {
    SharedPreferences.setMockInitialValues({});
    final cart = CartService.instance;
    await cart.clearCart();

    final headphones = Product(
      id: 'p1',
      name: 'Audífonos TWS',
      description: 'Bluetooth 5.3',
      price: 25.0,
      stock: 3,
      category: 'Audífonos',
      createdAt: DateTime(2026, 1, 1),
    );

    final added = await cart.addToCart(headphones, quantity: 2);
    expect(added, isTrue);
    expect(cart.totalCount, 2);
    expect(cart.totalAmount, 50.0);

    await cart.updateQuantity('p1', 3);
    expect(cart.totalCount, 3);
    expect(cart.totalAmount, 75.0);

    // Respects maxStock
    final overStock = await cart.addToCart(headphones, quantity: 1);
    expect(overStock, isFalse);

    await cart.removeItem('p1');
    expect(cart.totalCount, 0);
  });
}
