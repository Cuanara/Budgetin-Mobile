import '../../domain/entities/rollover.dart';

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map) {
    return {for (final e in value.entries) e.key.toString(): e.value};
  }
  return <String, dynamic>{};
}

/// Ambil isi `data` kalau response dibungkus {success, message, data}.
dynamic _unwrap(dynamic payload) {
  if (payload is Map && payload.containsKey('data')) return payload['data'];
  return payload;
}

dynamic _pick(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value != null) return value;
  }
  return null;
}

int _toInt(dynamic value) {
  if (value is num) return value.round();
  if (value is String) return double.tryParse(value)?.round() ?? 0;
  return 0;
}

/// GET /api/budgets/rollover/check
///
/// data: needs_rollover, is_rollover_completed, previous_month,
/// previous_year, total_budget, total_spent, remaining_budget, ...
RolloverCheck parseRolloverCheck(dynamic payload) {
  final data = _asMap(_unwrap(payload));
  final period = _asMap(data['period'] ?? data['previous_period']);

  final remaining = _toInt(
    _pick(data, [
      'remaining_budget',
      'remaining',
      'remaining_amount',
      'total_remaining',
      'leftover',
      'amount',
    ]),
  );

  final flag = _pick(data, [
    'needs_rollover',
    'should_show',
    'has_rollover',
    'show_popup',
    'show',
    'eligible',
    'can_rollover',
  ]);

  // Kalau rollover bulan lalu sudah dialokasikan, jangan tampilkan lagi.
  final completed = data['is_rollover_completed'] == true;

  return RolloverCheck(
    hasRollover: (flag is bool ? flag : true) && !completed && remaining > 0,
    remaining: remaining,
    income: _toInt(
      _pick(data, ['total_budget', 'total_income', 'income', 'budget']),
    ),
    used: _toInt(
      _pick(data, ['total_spent', 'total_used', 'used', 'spent']),
    ),
    month: _toInt(_pick(data, ['previous_month', 'month']) ?? period['month']),
    year: _toInt(_pick(data, ['previous_year', 'year']) ?? period['year']),
  );
}

List<RolloverHistoryItem> parseRolloverHistory(dynamic payload) {
  final raw = _unwrap(payload);

  dynamic list = raw;
  if (raw is Map) {
    final map = _asMap(raw);
    list = map['items'] ?? map['data'] ?? map['history'] ?? map['rollovers'];
  }
  if (list is! List) return const [];

  return [
    for (final item in list)
      if (item is Map) _parseHistoryItem(_asMap(item)),
  ];
}

RolloverHistoryItem _parseHistoryItem(Map<String, dynamic> m) {
  final destinationText = (_pick(m, [
            'target_type',
            'destination',
            'destination_type',
            'type',
          ]) ??
          '')
      .toString()
      .toLowerCase();

  final goalName = _pick(m, [
        'savings_goal_name',
        'goal_name',
        'savings_name',
        'destination_name',
        'target_name',
      ]) ??
      _asMap(m['savings_goal'])['name'];

  final isNextMonth = destinationText.contains('next_month') ||
      destinationText.contains('bulan_depan');

  final isSavings = !isNextMonth &&
      (destinationText.contains('sav') ||
          destinationText.contains('tabung') ||
          destinationText.contains('wishlist') ||
          goalName != null);

  final label = isSavings
      ? (goalName == null ? 'Tabungan' : 'Tabungan - $goalName')
      : 'Budget Bulan Depan';

  final dateText = _pick(m, [
    'allocated_at',
    'created_at',
    'date',
    'allocated_on',
  ])?.toString();

  return RolloverHistoryItem(
    id: (m['id'] ?? '').toString(),
    month: _toInt(_pick(m, ['source_month', 'month', 'period_month'])),
    year: _toInt(_pick(m, ['source_year', 'year', 'period_year'])),
    allocatedAt: dateText == null ? null : DateTime.tryParse(dateText)?.toLocal(),
    destination:
        isSavings ? RolloverDestination.savings : RolloverDestination.nextMonth,
    destinationLabel: label,
    amount: _toInt(
      _pick(m, ['amount', 'remaining_amount', 'rollover_amount', 'total']),
    ),
    totalIncome: _toInt(
      _pick(m, ['total_budget', 'total_income', 'income']),
    ),
    totalUsed: _toInt(
      _pick(m, ['total_spent', 'total_used', 'used', 'spent']),
    ),
  );
}