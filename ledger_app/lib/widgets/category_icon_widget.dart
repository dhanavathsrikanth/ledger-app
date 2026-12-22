import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class CategoryIconWidget extends StatelessWidget {
  final String iconName;
  final String colorHex;
  final double size;
  final double containerSize;
  final bool showBackground;

  const CategoryIconWidget({
    super.key,
    required this.iconName,
    required this.colorHex,
    this.size = 20,
    this.containerSize = 42,
    this.showBackground = true,
  });

  static const Map<String, IconData> iconMap = {
    'restaurant': Icons.restaurant_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'delivery_dining': Icons.delivery_dining_rounded,
    'fastfood': Icons.fastfood_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'local_bar': Icons.local_bar_rounded,
    'home': Icons.home_rounded,
    'apartment': Icons.apartment_rounded,
    'home_work': Icons.home_work_rounded,
    'handyman': Icons.handyman_rounded,
    'chair': Icons.chair_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'directions_car': Icons.directions_car_rounded,
    'local_gas_station': Icons.local_gas_station_rounded,
    'local_taxi': Icons.local_taxi_rounded,
    'directions_transit': Icons.directions_transit_rounded,
    'car_repair': Icons.car_repair_rounded,
    'local_parking': Icons.local_parking_rounded,
    'verified_user': Icons.verified_user_rounded,
    'bolt': Icons.bolt_rounded,
    'water_drop': Icons.water_drop_rounded,
    'smartphone': Icons.smartphone_rounded,
    'wifi': Icons.wifi_rounded,
    'tv': Icons.tv_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'checkroom': Icons.checkroom_rounded,
    'devices': Icons.devices_rounded,
    'local_mall': Icons.local_mall_rounded,
    'weekend': Icons.weekend_rounded,
    'watch': Icons.watch_rounded,
    'medical_services': Icons.medical_services_rounded,
    'local_hospital': Icons.local_hospital_rounded,
    'medication': Icons.medication_rounded,
    'biotech': Icons.biotech_rounded,
    'visibility': Icons.visibility_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'health_and_safety': Icons.health_and_safety_rounded,
    'movie': Icons.movie_rounded,
    'live_tv': Icons.live_tv_rounded,
    'theaters': Icons.theaters_rounded,
    'sports_esports': Icons.sports_esports_rounded,
    'library_music': Icons.library_music_rounded,
    'sports_tennis': Icons.sports_tennis_rounded,
    'autorenew': Icons.autorenew_rounded,
    'cloud': Icons.cloud_rounded,
    'auto_awesome': Icons.auto_awesome_rounded,
    'card_membership': Icons.card_membership_rounded,
    'headphones': Icons.headphones_rounded,
    'flight': Icons.flight_rounded,
    'flight_takeoff': Icons.flight_takeoff_rounded,
    'hotel': Icons.hotel_rounded,
    'luggage': Icons.luggage_rounded,
    'explore': Icons.explore_rounded,
    'badge': Icons.badge_rounded,
    'school': Icons.school_rounded,
    'account_balance': Icons.account_balance_rounded,
    'workspace_premium': Icons.workspace_premium_rounded,
    'menu_book': Icons.menu_book_rounded,
    'cast_for_education': Icons.cast_for_education_rounded,
    'spa': Icons.spa_rounded,
    'content_cut': Icons.content_cut_rounded,
    'face': Icons.face_rounded,
    'family_restroom': Icons.family_restroom_rounded,
    'child_care': Icons.child_care_rounded,
    'toys': Icons.toys_rounded,
    'diversity_1': Icons.diversity_1_rounded,
    'pets': Icons.pets_rounded,
    'credit_card': Icons.credit_card_rounded,
    'percent': Icons.percent_rounded,
    'gavel': Icons.gavel_rounded,
    'shield': Icons.shield_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'volunteer_activism': Icons.volunteer_activism_rounded,
    'celebration': Icons.celebration_rounded,
    'category': Icons.category_rounded,
    'payments': Icons.payments_rounded,
    'star': Icons.star_rounded,
    'schedule': Icons.schedule_rounded,
    'receipt': Icons.receipt_rounded,
    'laptop_mac': Icons.laptop_mac_rounded,
    'description': Icons.description_rounded,
    'support_agent': Icons.support_agent_rounded,
    'work': Icons.work_rounded,
    'storefront': Icons.storefront_rounded,
    'point_of_sale': Icons.point_of_sale_rounded,
    'handshake': Icons.handshake_rounded,
    'monetization_on': Icons.monetization_on_rounded,
    'trending_up': Icons.trending_up_rounded,
    'candlestick_chart': Icons.candlestick_chart_rounded,
    'pie_chart': Icons.pie_chart_rounded,
    'savings': Icons.savings_rounded,
    'currency_bitcoin': Icons.currency_bitcoin_rounded,
    'business': Icons.business_rounded,
    'redeem': Icons.redeem_rounded,
    'loyalty': Icons.loyalty_rounded,
    'currency_exchange': Icons.currency_exchange_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
  };

  static IconData resolve(String name) =>
      iconMap[name] ?? Icons.category_rounded;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.fromHex(colorHex);
    if (!showBackground) {
      return Icon(resolve(iconName), color: color, size: size);
    }
    return Container(
      width: containerSize,
      height: containerSize,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(containerSize * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Icon(resolve(iconName), color: color, size: size),
    );
  }
}
