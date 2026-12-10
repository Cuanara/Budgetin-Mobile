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
    this.remindWhenFunded = true,
  });

  final String id;
  final String name;
  final String? link;
  final int targetAmount;
  final int savedAmount;

  /// Nilai internal: 'goods' atau 'non_goods'.
  final String category;

  final int delayDays;
  final String createdAt;
  final String status;
  final bool delayDecided;
  final bool remindWhenFunded;

  factory WishlistModel.fromJson(Map<String, dynamic> json) {
    final rawCategory = _firstValue(json, const [
      'category',
      'category_name',
    ]);

    return WishlistModel(
      id: _toStringValue(
        _firstValue(json, const ['id', 'wishlist_id']),
      ),
      name: _toStringValue(
        _firstValue(json, const [
          'name',
          'item_name',
          'title',
        ]),
      ),
      link: _nullableString(
        _firstValue(json, const [
          'link',
          'purchase_url',
          'purchase_link',
        ]),
      ),
      targetAmount: _toInt(
        _firstValue(json, const [
          'target_amount',
          'targetAmount',
          'target_budget',
          'price',
        ]),
      ),
      savedAmount: _toInt(
        _firstValue(json, const [
          'saved_amount',
          'savedAmount',
          'saved',
        ]),
      ),
      category: _categoryCode(rawCategory),
      delayDays: _toInt(
        _firstValue(json, const [
          'delay_days',
          'delayDays',
        ]),
      ),
      createdAt: _toStringValue(
        _firstValue(json, const [
          'created_at',
          'createdAt',
          'added_at',
        ]),
      ),
      status: _toStringValue(
        _firstValue(json, const [
          'status',
          'wishlist_status',
        ]),
        fallback: 'active',
      ),
      delayDecided: _toBool(
        _firstValue(json, const [
          'delay_decided',
          'delayDecided',
        ]),
      ),
      remindWhenFunded: _toBool(
        _firstValue(json, const [
          'remind_when_funded',
          'remindWhenFunded',
        ]),
        fallback: true,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
      'remind_when_funded': remindWhenFunded,
    };
  }

  WishlistModel copyWith({
    String? status,
    bool? delayDecided,
    bool? remindWhenFunded,
  }) {
    return WishlistModel(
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
  }

  Wishlist toEntity() {
    final normalizedCategory = category.trim().toLowerCase();
    final normalizedStatus = status.trim().toLowerCase();

    return Wishlist(
      id: id,
      name: name,
      link: link == null || link!.trim().isEmpty ? null : link,
      targetAmount: targetAmount,
      savedAmount: savedAmount,
      category: normalizedCategory == 'non_goods'
          ? WishlistCategory.nonGoods
          : WishlistCategory.goods,
      delayDays: delayDays,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
      status: normalizedStatus == 'archived'
          ? WishlistStatus.archived
          : WishlistStatus.active,
      delayDecided: delayDecided,
      remindWhenFunded: remindWhenFunded,
    );
  }

  static dynamic _firstValue(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value != null) return value;
    }

    return null;
  }

  static String _toStringValue(
    dynamic value, {
    String fallback = '',
  }) {
    if (value is Map) {
      value = value['name'] ??
          value['label'] ??
          value['slug'] ??
          value['value'];
    }

    if (value == null) return fallback;

    final result = value.toString().trim();
    return result.isEmpty ? fallback : result;
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;

    final result = _toStringValue(value).trim();
    return result.isEmpty ? null : result;
  }

  static String _categoryCode(dynamic value) {
    final category = _toStringValue(
      value,
      fallback: 'Barang',
    ).toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');

    if (category.contains('non') || category.contains('bukan')) {
      return 'non_goods';
    }

    return 'goods';
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value == null) return 0;

    final text = value.toString().trim();

    final directNumber = num.tryParse(text);
    if (directNumber != null) return directNumber.toInt();

    // Mendukung angka seperti "Rp 1.000.000".
    final digits = text.replaceAll(RegExp(r'[^0-9-]'), '');
    return int.tryParse(digits) ?? 0;
  }

  static bool _toBool(
    dynamic value, {
    bool fallback = false,
  }) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value == null) return fallback;

    switch (value.toString().trim().toLowerCase()) {
      case 'true':
      case '1':
      case 'yes':
      case 'on':
        return true;

      case 'false':
      case '0':
      case 'no':
      case 'off':
        return false;

      default:
        return fallback;
    }
  }
}