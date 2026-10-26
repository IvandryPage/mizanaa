import 'package:flutter/material.dart';

class AppIcon {
  final String key;
  final IconData icon;

  const AppIcon(this.key, this.icon);
}

const List<AppIcon> appIcons = [
  // Money
  AppIcon('payments', Icons.payments),
  AppIcon('account_balance_wallet', Icons.account_balance_wallet),
  AppIcon('savings', Icons.savings),
  AppIcon('attach_money', Icons.attach_money),
  AppIcon('credit_card', Icons.credit_card),
  AppIcon('monetization_on', Icons.monetization_on),
  AppIcon('receipt_long', Icons.receipt_long),
  AppIcon('currency_exchange', Icons.currency_exchange),
  // Food
  AppIcon('restaurant', Icons.restaurant),
  AppIcon('lunch_dining', Icons.lunch_dining),
  AppIcon('local_cafe', Icons.local_cafe),
  AppIcon('local_bar', Icons.local_bar),
  AppIcon('fastfood', Icons.fastfood),
  AppIcon('local_pizza', Icons.local_pizza),
  AppIcon('icecream', Icons.icecream),
  AppIcon('cake', Icons.cake),
  // Transport
  AppIcon('directions_car', Icons.directions_car),
  AppIcon('commute', Icons.commute),
  AppIcon('local_gas_station', Icons.local_gas_station),
  AppIcon('local_parking', Icons.local_parking),
  AppIcon('local_taxi', Icons.local_taxi),
  AppIcon('local_taxi_outlined', Icons.local_taxi_outlined),
  AppIcon('directions_bus', Icons.directions_bus),
  AppIcon('flight', Icons.flight),
  AppIcon('train', Icons.train),
  AppIcon('airplanemode_active', Icons.airplanemode_active),
  // Home
  AppIcon('home', Icons.home),
  AppIcon('chair', Icons.chair),
  AppIcon('bed', Icons.bed),
  AppIcon('kitchen', Icons.kitchen),
  AppIcon('lightbulb_outline', Icons.lightbulb_outline),
  AppIcon('home_repair_service', Icons.home_repair_service),
  AppIcon('real_estate_agent', Icons.real_estate_agent),
  AppIcon('pets', Icons.pets),
  AppIcon('water_drop', Icons.water_drop),
  AppIcon('language', Icons.language),
  // Health
  AppIcon('local_hospital', Icons.local_hospital),
  AppIcon('medical_services', Icons.medical_services),
  AppIcon('medication', Icons.medication),
  AppIcon('fitness_center', Icons.fitness_center),
  AppIcon('sports_soccer', Icons.sports_soccer),
  AppIcon('monitor_heart', Icons.monitor_heart),
  AppIcon('self_improvement', Icons.self_improvement),
  AppIcon('spa', Icons.spa),
  AppIcon('description', Icons.description),
  // Shopping
  AppIcon('shopping_cart', Icons.shopping_cart),
  AppIcon('shopping_bag', Icons.shopping_bag),
  AppIcon('checkroom', Icons.checkroom),
  AppIcon('watch', Icons.watch),
  AppIcon('devices', Icons.devices),
  AppIcon('smartphone', Icons.smartphone),
  AppIcon('laptop', Icons.laptop),
  AppIcon('diamond', Icons.diamond),
  AppIcon('add_shopping_cart', Icons.add_shopping_cart),
  // Entertainment
  AppIcon('sports_esports', Icons.sports_esports),
  AppIcon('movie', Icons.movie),
  AppIcon('movie_filter', Icons.movie_filter),
  AppIcon('music_note', Icons.music_note),
  AppIcon('library_music', Icons.library_music),
  AppIcon('travel_explore', Icons.travel_explore),
  AppIcon('theater_comedy', Icons.theater_comedy),
  AppIcon('sports_basketball', Icons.sports_basketball),
  AppIcon('pool', Icons.pool),
  AppIcon('celebration', Icons.celebration),
  AppIcon('add_photo_alternate_outlined',
      Icons.add_photo_alternate_outlined),
  // Education
  AppIcon('school', Icons.school),
  AppIcon('menu_book', Icons.menu_book),
  AppIcon('library_books', Icons.library_books),
  AppIcon('science', Icons.science),
  AppIcon('workspace_premium', Icons.workspace_premium),
  AppIcon('lightbulb', Icons.lightbulb),
  AppIcon('psychology', Icons.psychology),
  AppIcon('translate', Icons.translate),
  // Family
  AppIcon('family_restroom', Icons.family_restroom),
  AppIcon('child_care', Icons.child_care),
  AppIcon('child_friendly', Icons.child_friendly),
  AppIcon('baby_changing_station', Icons.baby_changing_station),
  AppIcon('groups', Icons.groups),
  AppIcon('favorite', Icons.favorite),
  AppIcon('volunteer_activism', Icons.volunteer_activism),
  AppIcon('card_giftcard', Icons.card_giftcard),
  AppIcon('sentiment_dissatisfied', Icons.sentiment_dissatisfied),
  // Work and misc
  AppIcon('category_outlined', Icons.category_outlined),
  AppIcon('work_outline', Icons.work_outline),
  AppIcon('business_center', Icons.business_center),
  AppIcon('business_center_rounded', Icons.business_center_rounded),
  AppIcon('business', Icons.business),
  AppIcon('person', Icons.person),
  AppIcon('trending_up', Icons.trending_up),
  AppIcon('build', Icons.build),
  AppIcon('brush', Icons.brush),
  AppIcon('camera_alt', Icons.camera_alt),
  AppIcon('more_horiz', Icons.more_horiz),
  AppIcon('add_circle_outline', Icons.add_circle_outline),
];

final List<IconData> iconOptions =
    appIcons.map((appIcon) => appIcon.icon).toList(growable: false);

final Map<String, IconData> iconByKey = {
  for (final appIcon in appIcons) appIcon.key: appIcon.icon,
};

final Map<int, String> iconKeyByCodePoint = () {
  final keys = <int, String>{};
  for (final appIcon in appIcons) {
    keys.putIfAbsent(appIcon.icon.codePoint, () => appIcon.key);
  }
  return keys;
}();

String iconKeyFor(IconData icon) =>
    iconKeyByCodePoint[icon.codePoint] ?? 'material_${icon.codePoint}';

IconData? iconForKey(String? key) => key == null ? null : iconByKey[key];
