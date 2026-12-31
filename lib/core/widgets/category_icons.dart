import 'package:material_ui/material_ui.dart';

/// Icons are stored by key so the database never depends on font code points.
const categoryIcons = <String, IconData>{
  'salary': Icons.payments_outlined,
  'business': Icons.storefront_outlined,
  'freelance': Icons.laptop_mac_outlined,
  'investment': Icons.trending_up_rounded,
  'gift': Icons.card_giftcard_rounded,
  'food': Icons.restaurant_rounded,
  'shopping': Icons.shopping_bag_outlined,
  'home': Icons.home_outlined,
  'transport': Icons.directions_bus_outlined,
  'electricity': Icons.bolt_rounded,
  'internet': Icons.wifi_rounded,
  'medical': Icons.medical_services_outlined,
  'education': Icons.school_outlined,
  'entertainment': Icons.movie_outlined,
  'travel': Icons.flight_takeoff_rounded,
  'laptop': Icons.laptop_mac_outlined,
  'car': Icons.directions_car_outlined,
  'emergency': Icons.health_and_safety_outlined,
  'personal': Icons.star_outline_rounded,
  'other': Icons.category_outlined,
};

IconData categoryIcon(String key) =>
    categoryIcons[key] ?? Icons.category_outlined;
