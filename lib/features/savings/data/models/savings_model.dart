import '../../domain/entities/savings_overview.dart';
import '../../domain/entities/savings_target.dart';

int _toInt(dynamic value) {
  if (value is num) return value.toInt();

  final text = value?.toString().trim() ?? '';
  if (text.isEmpty) return 0;

  return num.tryParse(text)?.toInt() ?? 0;
}

bool _toBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;

  final text = value?.toString().toLowerCase();
  return text == 'true' || text == '1';
}

class SavingsTargetModel {
  const SavingsTargetModel({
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
  final int? target;
  final bool isWishlist;
  final String? link;

  factory SavingsTargetModel.fromJson(
    Map<String, dynamic> json, {
    bool forceWishlist = false,
  }) {
    final id = json['id']?.toString().trim();

    if (id == null || id.isEmpty) {
      throw const FormatException(
        'Target tabungan dari API tidak memiliki ID.',
      );
    }

    final rawName = json['name'] ?? json['item_name'];
    final rawTarget =
        json['target_amount'] ?? json['target'] ?? json['target_budget'];
    final rawSaved = json['current_amount'] ??
        json['saved'] ??
        json['saved_amount'] ??
        json['wishlist_wallet_balance'];

    final isWishlistItem = forceWishlist ||
        _toBool(json['is_wishlist']) ||
        _toBool(json['in_savings']) ||
        json['savings_goal_id'] != null;

    return SavingsTargetModel(
      id: id,
      name: rawName?.toString() ?? '',
      saved: _toInt(rawSaved),
      target: rawTarget == null ? null : _toInt(rawTarget),
      isWishlist: isWishlistItem,
      link: (json['link'] ?? json['purchase_url'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'saved': saved,
        'target': target,
        'is_wishlist': isWishlist,
        'link': link,
      };

  SavingsTargetModel copyWith({int? saved}) {
    return SavingsTargetModel(
      id: id,
      name: name,
      saved: saved ?? this.saved,
      target: target,
      isWishlist: isWishlist,
      link: link,
    );
  }

  SavingsTarget toEntity() => SavingsTarget(
        id: id,
        name: name,
        saved: saved,
        target: target,
        isWishlist: isWishlist,
        link: (link == null || link!.isEmpty) ? null : link,
      );
}

class SavingsOverviewModel {
  const SavingsOverviewModel({
    required this.balance,
    required this.targets,
  });

  final int balance;
  final List<SavingsTargetModel> targets;

  factory SavingsOverviewModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];

    dynamic rawTargets;
    dynamic rawBalance = json['balance'];

    if (rawData is List) {
      rawTargets = rawData;
    } else if (rawData is Map) {
      final data = Map<String, dynamic>.from(rawData);

      rawTargets =
          data['targets'] ?? data['goals'] ?? data['savings_goals'];

      rawBalance ??= data['balance'] ?? data['available_balance'];
    } else {
      rawTargets = json['targets'];
    }

    rawTargets ??= const <dynamic>[];

    if (rawTargets is! List) {
      throw const FormatException(
        'Format daftar target tabungan dari API tidak valid.',
      );
    }

    final targets = <SavingsTargetModel>[];

    for (final item in rawTargets) {
      if (item is! Map) {
        throw const FormatException(
          'Item target tabungan dari API tidak valid.',
        );
      }

      final map = Map<String, dynamic>.from(item);
      final isGoalContainer = _toBool(map['is_wishlist']) ||
          map['name']?.toString().trim().toLowerCase() == 'wishlist';

      // Wadah utama "Wishlist" tidak dimasukkan sebagai item target/wishlist.
      if (!isGoalContainer) {
        targets.add(SavingsTargetModel.fromJson(map));
      }

      // Ambil item wishlist aktual dari nested array "wishlists".
      final nestedWishlists = map['wishlists'];
      if (nestedWishlists is List) {
        for (final w in nestedWishlists) {
          if (w is! Map) continue;
          targets.add(
            SavingsTargetModel.fromJson(
              Map<String, dynamic>.from(w),
              forceWishlist: true,
            ),
          );
        }
      }
    }

    return SavingsOverviewModel(
      balance: _toInt(rawBalance),
      targets: targets,
    );
  }

  Map<String, dynamic> toJson() => {
        'balance': balance,
        'targets': targets.map((target) => target.toJson()).toList(),
      };

  SavingsOverview toEntity() => SavingsOverview(
        balance: balance,
        targets: targets.map((target) => target.toEntity()).toList(),
      );
}