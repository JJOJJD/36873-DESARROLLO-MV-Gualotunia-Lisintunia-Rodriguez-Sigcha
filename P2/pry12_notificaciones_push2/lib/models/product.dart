import 'package:cloud_firestore/cloud_firestore.dart';

class ProductCategories {
  static const List<String> all = [
    'Audífonos',
    'Estuches',
    'Cargadores',
    'Cables',
    'Protectores',
    'Soportes',
    'Otros',
  ];
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.category,
    this.imageUrl,
    this.imageBase64,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final int stock;
  final String category;
  final String? imageUrl;
  final String? imageBase64;
  final DateTime createdAt;

  bool get hasStock => stock > 0;

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    int? stock,
    String? category,
    String? imageUrl,
    String? imageBase64,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      imageBase64: imageBase64 ?? this.imageBase64,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'stock': stock,
      'category': category,
      'imageUrl': imageUrl,
      'imageBase64': imageBase64,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Product.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawCreated = data['createdAt'];
    DateTime created;
    if (rawCreated is Timestamp) {
      created = rawCreated.toDate();
    } else {
      created = DateTime.now();
    }

    return Product(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      price: (data['price'] is num) ? (data['price'] as num).toDouble() : 0.0,
      stock: (data['stock'] is num) ? (data['stock'] as num).toInt() : 0,
      category: (data['category'] ?? 'Otros').toString(),
      imageUrl: data['imageUrl']?.toString(),
      imageBase64: data['imageBase64']?.toString(),
      createdAt: created,
    );
  }
}
