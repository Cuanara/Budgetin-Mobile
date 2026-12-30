enum WishlistCategory { goods, nonGoods }

extension WishlistCategoryLabel on WishlistCategory {
  String get label => this == WishlistCategory.goods ? 'Barang' : 'Bukan Barang';
}

enum WishlistStatus { active, archived }

/// Fase kartu: menentukan teks status & tombol.
enum WishlistPhase { ready, delaying, delayEnded }

class Wishlist {
  const Wishlist({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.category,
    required this.delayDays,
    required this.createdAt,
    this.link,
    this.status = WishlistStatus.active,
    this.delayDecided = false,
    this.remindWhenFunded = true,
  });

  final String id;
  final String name;
  final String? link;
  final int targetAmount;
  final int savedAmount;
  final WishlistCategory category;
  final int delayDays;
  final DateTime createdAt;
  final WishlistStatus status;
  final bool remindWhenFunded;

  /// True kalau user sudah menjawab "Jadi dibeli?" setelah masa tunda habis.
  final bool delayDecided;

  DateTime get delayEndsAt => createdAt.add(Duration(days: delayDays));

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  bool get isDelayOver {
    final today = _dateOnly(DateTime.now());
    final endDate = _dateOnly(delayEndsAt);
    return !today.isBefore(endDate);
  }

  int get remainingDelayDays {
    if (isDelayOver) return 0;
    final today = _dateOnly(DateTime.now());
    final endDate = _dateOnly(delayEndsAt);
    final days = endDate.difference(today).inDays;
    return days > 0 ? days : 0;
  }

  double get progress => targetAmount <= 0
      ? 0
      : (savedAmount / targetAmount).clamp(0.0, 1.0).toDouble();

  int get percent => (progress * 100).floor();

  int get remainingAmount {
    final r = targetAmount - savedAmount;
    return r < 0 ? 0 : r;
  }

  bool get isFunded => savedAmount >= targetAmount;

  WishlistPhase get phase {
    if (isFunded) return WishlistPhase.ready;
    if (!isDelayOver) return WishlistPhase.delaying;
    return WishlistPhase.delayEnded;
  }

  Wishlist copyWith({
    int? savedAmount,
    WishlistStatus? status,
    bool? delayDecided,
    bool? remindWhenFunded,
  }) =>
      Wishlist(
        id: id,
        name: name,
        link: link,
        targetAmount: targetAmount,
        savedAmount: savedAmount ?? this.savedAmount,
        category: category,
        delayDays: delayDays,
        createdAt: createdAt,
        status: status ?? this.status,
        delayDecided: delayDecided ?? this.delayDecided,
        remindWhenFunded: remindWhenFunded ?? this.remindWhenFunded,
      );
}