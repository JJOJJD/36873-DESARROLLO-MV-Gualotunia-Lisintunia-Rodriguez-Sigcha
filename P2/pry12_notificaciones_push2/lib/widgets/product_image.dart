import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.category,
    this.imageBase64,
    this.imageUrl,
    this.borderRadius = 12,
    this.fit = BoxFit.cover,
    this.iconSize = 40,
  });

  final String category;
  final String? imageBase64;
  final String? imageUrl;
  final double borderRadius;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    Widget child;

    if (imageBase64 != null && imageBase64!.trim().isNotEmpty) {
      final bytes = _decodeBase64(imageBase64!);
      if (bytes != null) {
        child = Image.memory(
          bytes,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, _, _) => _CategoryPlaceholder(
            category: category,
            iconSize: iconSize,
          ),
        );
      } else {
        child = _CategoryPlaceholder(category: category, iconSize: iconSize);
      }
    } else if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      child = Image.network(
        imageUrl!.trim(),
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, widget, progress) {
          if (progress == null) return widget;
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        },
        errorBuilder: (_, _, _) => _CategoryPlaceholder(
          category: category,
          iconSize: iconSize,
        ),
      );
    } else {
      child = _CategoryPlaceholder(category: category, iconSize: iconSize);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: child,
    );
  }

  Uint8List? _decodeBase64(String raw) {
    try {
      final cleaned = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(cleaned);
    } catch (_) {
      return null;
    }
  }
}

class _CategoryPlaceholder extends StatelessWidget {
  const _CategoryPlaceholder({
    required this.category,
    required this.iconSize,
  });

  final String category;
  final double iconSize;

  IconData _iconForCategory() {
    switch (category.toLowerCase()) {
      case 'audífonos':
      case 'audifonos':
        return Icons.headphones_rounded;
      case 'estuches':
        return Icons.phone_android_rounded;
      case 'cargadores':
        return Icons.battery_charging_full_rounded;
      case 'cables':
        return Icons.cable_rounded;
      case 'protectores':
        return Icons.shield_rounded;
      case 'soportes':
        return Icons.phonelink_setup_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  List<Color> _colorsForCategory(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    switch (category.toLowerCase()) {
      case 'audífonos':
      case 'audifonos':
        return [Colors.indigo.shade100, Colors.blue.shade50];
      case 'estuches':
        return [Colors.deepOrange.shade100, Colors.amber.shade50];
      case 'cargadores':
        return [Colors.teal.shade100, Colors.green.shade50];
      case 'cables':
        return [Colors.purple.shade100, Colors.pink.shade50];
      case 'protectores':
        return [Colors.cyan.shade100, Colors.lightBlue.shade50];
      case 'soportes':
        return [Colors.brown.shade100, Colors.orange.shade50];
      default:
        return [scheme.primaryContainer, scheme.surfaceContainerHighest];
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colorsForCategory(context);
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          _iconForCategory(),
          size: iconSize,
          color: Colors.black54,
        ),
      ),
    );
  }
}
