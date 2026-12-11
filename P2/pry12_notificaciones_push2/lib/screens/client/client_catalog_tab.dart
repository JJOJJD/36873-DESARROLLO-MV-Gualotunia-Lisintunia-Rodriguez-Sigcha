import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/cart_service.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/product_image.dart';

class ClientCatalogTab extends StatefulWidget {
  const ClientCatalogTab({super.key, required this.onGoToCart});

  final VoidCallback onGoToCart;

  @override
  State<ClientCatalogTab> createState() => _ClientCatalogTabState();
}

class _ClientCatalogTabState extends State<ClientCatalogTab> {
  String _searchQuery = '';
  String _selectedCategory = 'Todos';

  @override
  Widget build(BuildContext context) {
    final cart = CartService.instance;
    final categories = ['Todos', ...ProductCategories.all];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Buscar audífonos, estuches, cargadores...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () => setState(() => _searchQuery = ''),
                    )
                  : null,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final selected = cat == _selectedCategory;
              return FilterChip(
                label: Text(cat),
                selected: selected,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<Product>>(
            stream: FirestoreService.instance.watchProducts(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Error cargando catálogo:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final allProducts = snapshot.data ?? [];
              if (allProducts.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'El catálogo está vacío',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Cambia a Modo Admin arriba para agregar accesorios o cargar productos de ejemplo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final filtered = allProducts.where((p) {
                final matchesCategory = _selectedCategory == 'Todos' ||
                    p.category == _selectedCategory;
                final q = _searchQuery.trim().toLowerCase();
                final matchesQuery = q.isEmpty ||
                    p.name.toLowerCase().contains(q) ||
                    p.description.toLowerCase().contains(q) ||
                    p.category.toLowerCase().contains(q);
                return matchesCategory && matchesQuery;
              }).toList();

              if (filtered.isEmpty) {
                return const Center(
                  child: Text('No se encontraron accesorios con ese filtro.'),
                );
              }

              return ListenableBuilder(
                listenable: cart,
                builder: (context, _) {
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.67,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      final qtyInCart = cart.getQuantity(product.id);
                      return _ProductCard(
                        product: product,
                        qtyInCart: qtyInCart,
                        onTap: () => _showProductDetail(context, product),
                        onAdd: () async {
                          final ok = await cart.addToCart(product);
                          if (!context.mounted) return;
                          if (ok) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${product.name} agregado'),
                                duration: const Duration(seconds: 2),
                                action: SnackBarAction(
                                  label: 'Ver carrito',
                                  onPressed: widget.onGoToCart,
                                ),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('No hay más stock disponible'),
                              ),
                            );
                          }
                        },
                        onIncrement: () =>
                            cart.updateQuantity(product.id, qtyInCart + 1),
                        onDecrement: () =>
                            cart.updateQuantity(product.id, qtyInCart - 1),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showProductDetail(BuildContext context, Product product) {
    final cart = CartService.instance;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 210,
                child: ProductImage(
                  category: product.category,
                  imageBase64: product.imageBase64,
                  imageUrl: product.imageUrl,
                  borderRadius: 16,
                  iconSize: 64,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Chip(
                    label: Text(product.category),
                    visualDensity: VisualDensity.compact,
                  ),
                  const Spacer(),
                  Text(
                    product.hasStock
                        ? 'Stock: ${product.stock} uds.'
                        : 'Agotado',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: product.hasStock ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                AppFormatters.price(product.price),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                product.description.isEmpty
                    ? 'Accesorio para celular de alta calidad.'
                    : product.description,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: product.hasStock
                    ? () async {
                        final ok = await cart.addToCart(product);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? '${product.name} agregado al carrito'
                                  : 'Stock máximo alcanzado en el carrito',
                            ),
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(
                  product.hasStock ? 'Agregar al carrito' : 'Sin stock',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.qtyInCart,
    required this.onTap,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  final Product product;
  final int qtyInCart;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductImage(
                    category: product.category,
                    imageBase64: product.imageBase64,
                    imageUrl: product.imageUrl,
                    borderRadius: 0,
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        product.category,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (!product.hasStock || product.stock <= 5)
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: !product.hasStock
                              ? Colors.red.shade700
                              : Colors.orange.shade800,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          !product.hasStock
                              ? 'Agotado'
                              : 'Quedan ${product.stock}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatters.price(product.price),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (qtyInCart == 0)
                    SizedBox(
                      width: double.infinity,
                      height: 34,
                      child: FilledButton.tonalIcon(
                        onPressed: product.hasStock ? onAdd : null,
                        icon: const Icon(Icons.add_shopping_cart, size: 16),
                        label: const Text(
                          'Agregar',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 34),
                            onPressed: onDecrement,
                            icon: const Icon(Icons.remove, size: 18),
                          ),
                          Text(
                            '$qtyInCart',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 34),
                            onPressed: qtyInCart < product.stock
                                ? onIncrement
                                : null,
                            icon: const Icon(Icons.add, size: 18),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
