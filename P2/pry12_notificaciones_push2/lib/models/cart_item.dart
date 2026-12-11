import 'product.dart';

class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.category,
    required this.quantity,
    required this.maxStock,
    this.imageUrl,
    this.imageBase64,
  });

  final String productId;
  final String name;
  final double price;
  final String category;
  final int quantity;
  final int maxStock;
  final String? imageUrl;
  final String? imageBase64;

  double get subtotal => price * quantity;

  factory CartItem.fromProduct(Product product, {int quantity = 1}) {
    return CartItem(
      productId: product.id,
      name: product.name,
      price: product.price,
      category: product.category,
      quantity: quantity,
      maxStock: product.stock,
      imageUrl: product.imageUrl,
      imageBase64: product.imageBase64,
    );
  }

  CartItem copyWith({
    int? quantity,
    int? maxStock,
    double? price,
    String? name,
    String? imageUrl,
    String? imageBase64,
  }) {
    return CartItem(
      productId: productId,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category,
      quantity: quantity ?? this.quantity,
      maxStock: maxStock ?? this.maxStock,
      imageUrl: imageUrl ?? this.imageUrl,
      imageBase64: imageBase64 ?? this.imageBase64,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'category': category,
      'quantity': quantity,
      'maxStock': maxStock,
      'imageUrl': imageUrl,
      'imageBase64': imageBase64,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      productId: (json['productId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
      category: (json['category'] ?? 'Otros').toString(),
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toInt() : 1,
      maxStock: (json['maxStock'] is num) ? (json['maxStock'] as num).toInt() : 99,
      imageUrl: json['imageUrl']?.toString(),
      imageBase64: json['imageBase64']?.toString(),
    );
  }
}
