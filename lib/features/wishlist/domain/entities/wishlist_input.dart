import 'wishlist.dart';

class WishlistInput {
  const WishlistInput({
    required this.name,
    required this.targetAmount,
    required this.category,
    required this.delayDays,
    this.link,
  });

  final String name;
  final String? link;
  final int targetAmount;
  final WishlistCategory category;
  final int delayDays;
}