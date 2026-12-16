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

  factory SavingsTargetModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim();

    if (id == null || id.isEmpty) {
      throw const FormatException(
        'Target tabungan dari API tidak memiliki ID.',
      );
    }

    // API: target_amount dan current_amount.
    // Fallback: target dan saved untuk data lokal lama.
    final rawTarget = json['target_amount'] ?? json['target'];
    final rawSaved = json['current_amount'] ?? json['saved'];

    return SavingsTargetModel(
      id: id,
      name: json['name']?.toString() ?? '',
      saved: _toInt(rawSaved),
      target: rawTarget == null ? null : _toInt(rawTarget),
      isWishlist: _toBool(json['is_wishlist']),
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
      // Format API saat ini:
      // { "status": "success", "data": [ ...target ] }
      rawTargets = rawData;
    } else if (rawData is Map) {
      // Mendukung response yang membungkus daftar di dalam object.
      final data = Map<String, dynamic>.from(rawData);

      rawTargets =
          data['targets'] ?? data['goals'] ?? data['savings_goals'];

      rawBalance ??= data['balance'] ?? data['available_balance'];
    } else {
      // Fallback untuk format data lokal lama.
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

      targets.add(
        SavingsTargetModel.fromJson(
          Map<String, dynamic>.from(item),
        ),
      );
    }

    return SavingsOverviewModel(
      // GET /savings-goals yang kamu kirim tidak memiliki field saldo.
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