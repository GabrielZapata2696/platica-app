import 'package:flutter/material.dart';

/// Íconos de categoría por clave. Constantes para que el tree-shaking
/// de íconos funcione en el build release.
const Map<String, IconData> iconos = {
  'restaurant': Icons.restaurant,
  'shopping_cart': Icons.shopping_cart,
  'directions_car': Icons.directions_car,
  'bolt': Icons.bolt,
  'favorite': Icons.favorite,
  'movie': Icons.movie,
  'more_horiz': Icons.more_horiz,
  'local_cafe': Icons.local_cafe,
  'home': Icons.home,
  'school': Icons.school,
  'pets': Icons.pets,
  'flight': Icons.flight,
  'sports_esports': Icons.sports_esports,
  'phone_android': Icons.phone_android,
  'checkroom': Icons.checkroom,
  'fitness_center': Icons.fitness_center,
  'local_gas_station': Icons.local_gas_station,
  'savings': Icons.savings,
  'card_giftcard': Icons.card_giftcard,
  'build': Icons.build,
  'child_care': Icons.child_care,
  'medical_services': Icons.medical_services,
  'wifi': Icons.wifi,
  'water_drop': Icons.water_drop,
  'subscriptions': Icons.subscriptions,
};

/// Colores de categoría que se pueden elegir (ARGB).
const coloresCategoria = [
  0xFFE08A1E,
  0xFF2E9E5B,
  0xFF3B7DD8,
  0xFFD9544D,
  0xFFC2477F,
  0xFF7B5CD6,
  0xFF7A7A7A,
  0xFFD4A017,
  0xFFB5651D,
  0xFF2AA7B8,
];

/// Color de categoría legible en el brillo actual: en oscuro se aclara.
Color colorCategoria(int argb, Brightness brillo) {
  final c = Color(argb);
  if (brillo == Brightness.light) return c;
  final h = HSLColor.fromColor(c);
  return h.withLightness(h.lightness.clamp(0.6, 0.8)).toColor();
}
