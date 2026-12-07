import '../../domain/entities/savings_overview.dart';
import '../../domain/entities/savings_target.dart';

int _toInt(dynamic v) {
  if (v is num) return v.toInt();
  return num.tryParse(v?.toString() ?? '')?.toInt() ?? 0;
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

  factory SavingsTargetModel.fromJson(Map<String, dynamic> json) {
    return SavingsTargetModel(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      saved: _toInt(json['saved']),
      target: json['target'] == null ? null : _toInt(json['target']),
      isWishlist: json['is_wishlist'] == true,
      link: json['link']?.toString(),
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

  SavingsTargetModel copyWith({int? saved}) => SavingsTargetModel(
        id: id,
        name: name,
        saved: saved ?? this.saved,
        target: target,
        isWishlist: isWishlist,
        link: link,
      );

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
  const SavingsOverviewModel({required this.balance, required this.targets});

  final int balance;
  final List<SavingsTargetModel> targets;

  factory SavingsOverviewModel.fromJson(Map<String, dynamic> json) {
    final list = json['targets'] as List<dynamic>? ?? [];
    return SavingsOverviewModel(
      balance: _toInt(json['balance']),
      targets: list
          .map((e) => SavingsTargetModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'balance': balance,
        'targets': targets.map((e) => e.toJson()).toList(),
      };

  SavingsOverview toEntity() => SavingsOverview(
        balance: balance,
        targets: targets.map((e) => e.toEntity()).toList(),
      );
}