class SavingsTarget {
  const SavingsTarget({
    required this.id,
    required this.name,
    required this.saved,
    this.target,
    this.isWishlist = false,
    this.link,
  });

  final String id;
  final String name;
  final int saved;

  /// Opsional. Null = target tanpa batas nominal.
  final int? target;

  /// True kalau berasal dari Wishlist yang dipindahkan.
  final bool isWishlist;
  final String? link;

  bool get hasTarget => target != null && target! > 0;

  double get progress =>
      hasTarget ? (saved / target!).clamp(0.0, 1.0).toDouble() : 0;

  int get percent => (progress * 100).floor();

  int get remaining => hasTarget ? (target! - saved).clamp(0, target!).toInt() : 0;

  bool get isFunded => hasTarget && saved >= target!;
}