import '../../domain/entities/wishlist.dart';

class WishlistModel {
  const WishlistModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.category,
    required this.delayDays,
    required this.createdAt,
    this.link,
    this.status = 'active',
    this.delayDecided = false,
    this.remindWhenFunded = true
  });

  final String id;
  final String name;
  final String? link;
  final int targetAmount;
  final int savedAmount;
  final String category; // 'goods' | 'non_goods'
  final int delayDays;
  final String createdAt; // ISO 8601
  final String status; // 'active' | 'archived'
  final bool delayDecided;
  final bool remindWhenFunded;

  factory WishlistModel.fromJson(Map<String, dynamic> json) {
    return WishlistModel(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      link: json['link']?.toString(),
      targetAmount: _toInt(json['target_amount']),
      savedAmount: _toInt(json['saved_amount']),
      category: json['category']?.toString() ?? 'goods',
      delayDays: _toInt(json['delay_days']),
      createdAt: json['created_at']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      delayDecided: json['delay_decided'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'link': link,
    'target_amount': targetAmount,
    'saved_amount': savedAmount,
    'category': category,
    'delay_days': delayDays,
    'created_at': createdAt,
    'status': status,
    'delay_decided': delayDecided,
  };

  // constructor:  this.remindWhenFunded = true,
  // field:        final bool remindWhenFunded;
  // fromJson:     remindWhenFunded: json['remind_when_funded'] != false,
  // toJson:       'remind_when_funded': remindWhenFunded,
  // toEntity:     remindWhenFunded: remindWhenFunded,

  WishlistModel copyWith({
    String? status,
    bool? delayDecided,
    bool? remindWhenFunded,
  }) => WishlistModel(
    id: id,
    name: name,
    link: link,
    targetAmount: targetAmount,
    savedAmount: savedAmount,
    category: category,
    delayDays: delayDays,
    createdAt: createdAt,
    status: status ?? this.status,
    delayDecided: delayDecided ?? this.delayDecided,
    remindWhenFunded: remindWhenFunded ?? this.remindWhenFunded,
  );

  static int _toInt(dynamic v) {
    if (v is num) return v.toInt();
    return num.tryParse(v?.toString() ?? '')?.toInt() ?? 0;
  }

  Wishlist toEntity() => Wishlist(
    id: id,
    name: name,
    link: (link == null || link!.isEmpty) ? null : link,
    targetAmount: targetAmount,
    savedAmount: savedAmount,
    category: category == 'non_goods'
        ? WishlistCategory.nonGoods
        : WishlistCategory.goods,
    delayDays: delayDays,
    createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
    status: status == 'archived'
        ? WishlistStatus.archived
        : WishlistStatus.active,
    delayDecided: delayDecided,
  );
}
