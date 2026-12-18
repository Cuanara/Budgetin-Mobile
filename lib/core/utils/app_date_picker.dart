import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const _monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const _monthLong = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

// Senin sebagai hari pertama
const _weekdayShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _weekdayLong = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

enum _CalendarView { days, months, years }

Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final first = _dateOnly(firstDate);
  final last = _dateOnly(lastDate);
  final initial = _clampDate(_dateOnly(initialDate), first, last);

  return showDialog<DateTime>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black54,
    builder: (_) => _CompactDatePickerDialog(
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    ),
  );
}

Future<DateTimeRange?> showAppDateRangePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? initialStart,
  DateTime? initialEnd,
}) {
  final first = _dateOnly(firstDate);
  final last = _dateOnly(lastDate);
  final start = initialStart == null
      ? first
      : _clampDate(_dateOnly(initialStart), first, last);
  final end = initialEnd == null
      ? start
      : _clampDate(_dateOnly(initialEnd), start, last);

  return showDialog<DateTimeRange>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black54,
    builder: (_) => _CompactDateRangePickerDialog(
      firstDate: first,
      lastDate: last,
      initialStart: start,
      initialEnd: end,
    ),
  );
}

DateTime _dateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}

DateTime _clampDate(DateTime date, DateTime first, DateTime last) {
  if (date.isBefore(first)) return first;
  if (date.isAfter(last)) return last;
  return date;
}

String formatAppDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = date.year.toString().padLeft(4, '0');

  return '$day/$month/$year';
}

/// "Min, 1 Nov 2026"
String _formatHeader(DateTime d) {
  return '${_weekdayLong[d.weekday - 1]}, ${d.day} '
      '${_monthShort[d.month - 1]} ${d.year}';
}

class _CompactDatePickerDialog extends StatefulWidget {
  const _CompactDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_CompactDatePickerDialog> createState() =>
      _CompactDatePickerDialogState();
}

class _CompactDatePickerDialogState extends State<_CompactDatePickerDialog> {
  static const _navBg = Color(0xFFF0F6F2);
  static const _navBorder = Color(0xFFDDEAE0);
  static const _outsideColor = Color(0xFF8A9A90);

  late DateTime _selectedDate;
  late DateTime _visibleMonth;
  late final ScrollController _yearScrollController;

  _CalendarView _view = _CalendarView.days;

  DateTime get _firstMonth =>
      DateTime(widget.firstDate.year, widget.firstDate.month);

  DateTime get _lastMonth =>
      DateTime(widget.lastDate.year, widget.lastDate.month);

  int get _yearCount => widget.lastDate.year - widget.firstDate.year + 1;

  @override
  void initState() {
    super.initState();

    _selectedDate = widget.initialDate;
    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);

    final yearIndex = _selectedDate.year - widget.firstDate.year;
    _yearScrollController = ScrollController(
      initialScrollOffset: (yearIndex ~/ 4) * 38.0,
    );
  }

  @override
  void dispose() {
    _yearScrollController.dispose();
    super.dispose();
  }

  bool _isDateInRange(DateTime date) {
    return !date.isBefore(widget.firstDate) && !date.isAfter(widget.lastDate);
  }

  bool _isMonthInRange(int year, int month) {
    final date = DateTime(year, month);
    return !date.isBefore(_firstMonth) && !date.isAfter(_lastMonth);
  }

  bool _canMoveMonth(int amount) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + amount);
    return !next.isBefore(_firstMonth) && !next.isAfter(_lastMonth);
  }

  DateTime _monthWithinRange(int year, int month) {
    final date = DateTime(year, month);

    if (date.isBefore(_firstMonth)) return _firstMonth;
    if (date.isAfter(_lastMonth)) return _lastMonth;

    return date;
  }

  void _moveMonth(int amount) {
    if (!_canMoveMonth(amount)) return;

    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + amount,
      );
    });
  }

  void _moveYear(int amount) {
    final year = _visibleMonth.year + amount;

    if (year < widget.firstDate.year || year > widget.lastDate.year) {
      return;
    }

    setState(() {
      _visibleMonth = _monthWithinRange(year, _visibleMonth.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SizedBox(
          width: 340,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _formatHeader(_selectedDate),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.inputBorder),
                const SizedBox(height: 10),
                _buildCalendarContent(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      height: 34,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Batal',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 34,
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.of(context).pop(_selectedDate),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Pilih',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarContent() {
    switch (_view) {
      case _CalendarView.days:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDayNavigation(),
            const SizedBox(height: 10),
            _buildWeekdays(),
            const SizedBox(height: 4),
            _buildDaysGrid(),
          ],
        );

      case _CalendarView.months:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildYearNavigation(),
            const SizedBox(height: 8),
            _buildMonthsGrid(),
          ],
        );

      case _CalendarView.years:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildYearPickerHeader(),
            const SizedBox(height: 8),
            _buildYearsGrid(),
          ],
        );
    }
  }

  Widget _buildDayNavigation() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _arrowButton(
            Icons.chevron_left,
            enabled: _canMoveMonth(-1),
            onPressed: () => _moveMonth(-1),
          ),
          Expanded(
            child: TextButton(
              onPressed: () => setState(() => _view = _CalendarView.months),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${_monthLong[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, size: 18),
                ],
              ),
            ),
          ),
          _arrowButton(
            Icons.chevron_right,
            enabled: _canMoveMonth(1),
            onPressed: () => _moveMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdays() {
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          for (final w in _weekdayShort)
            Expanded(
              child: Center(
                child: Text(
                  w,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDaysGrid() {
    final year = _visibleMonth.year;
    final month = _visibleMonth.month;

    final firstDayOffset = DateTime(year, month, 1).weekday - 1;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final rowCount = (firstDayOffset + daysInMonth + 6) ~/ 7;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rowCount * 7,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: 40,
      ),
      itemBuilder: (context, index) {
        final date = DateTime(year, month, index - firstDayOffset + 1);
        final inMonth = date.month == month;
        final enabled = _isDateInRange(date);
        final selected = date == _selectedDate;
        final isToday = date == today;

        Color textColor;
        if (selected) {
          textColor = Colors.white;
        } else if (!enabled) {
          textColor = AppColors.textSecondary.withValues(alpha: 0.35);
        } else if (!inMonth) {
          textColor = _outsideColor;
        } else {
          textColor = AppColors.textPrimary;
        }

        return Center(
          child: InkWell(
            onTap: enabled
                ? () => setState(() {
                      _selectedDate = date;
                      if (!inMonth) {
                        _visibleMonth = DateTime(date.year, date.month);
                      }
                    })
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: isToday && !selected
                    ? Border.all(color: AppColors.textPrimary, width: 1.6)
                    : null,
              ),
              child: Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected || isToday
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildYearNavigation() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _arrowButton(
            Icons.chevron_left,
            enabled: _visibleMonth.year > widget.firstDate.year,
            onPressed: () => _moveYear(-1),
          ),
          Expanded(
            child: TextButton(
              onPressed: () => setState(() => _view = _CalendarView.years),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                '${_visibleMonth.year}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          _arrowButton(
            Icons.chevron_right,
            enabled: _visibleMonth.year < widget.lastDate.year,
            onPressed: () => _moveYear(1),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthsGrid() {
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 12,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 46,
      ),
      itemBuilder: (context, index) {
        final month = index + 1;
        final enabled = _isMonthInRange(_visibleMonth.year, month);
        final selected = month == _visibleMonth.month;

        return Center(
          child: InkWell(
            onTap: enabled
                ? () {
                    setState(() {
                      _visibleMonth = DateTime(_visibleMonth.year, month);
                      _view = _CalendarView.days;
                    });
                  }
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 70,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _monthShort[index],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: !enabled
                      ? AppColors.textSecondary.withValues(alpha: 0.4)
                      : selected
                          ? Colors.white
                          : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildYearPickerHeader() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _arrowButton(
            Icons.chevron_left,
            enabled: true,
            onPressed: () => setState(() => _view = _CalendarView.months),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'Pilih tahun',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildYearsGrid() {
    final rowCount = (_yearCount + 3) ~/ 4;
    final contentHeight = rowCount * 34.0 + (rowCount - 1) * 4.0;
    final height = contentHeight > 190 ? 190.0 : contentHeight;

    return SizedBox(
      height: height,
      child: GridView.builder(
        controller: _yearScrollController,
        padding: EdgeInsets.zero,
        itemCount: _yearCount,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisExtent: 34,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemBuilder: (context, index) {
          final year = widget.firstDate.year + index;
          final selected = year == _visibleMonth.year;

          return InkWell(
            onTap: () {
              setState(() {
                _visibleMonth = _monthWithinRange(year, _visibleMonth.month);
                _view = _CalendarView.months;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$year',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _arrowButton(
    IconData icon, {
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: _navBg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _navBorder),
            ),
            child: Icon(icon, size: 18, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _CompactDateRangePickerDialog extends StatefulWidget {
  const _CompactDateRangePickerDialog({
    required this.firstDate,
    required this.lastDate,
    required this.initialStart,
    required this.initialEnd,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime initialStart;
  final DateTime initialEnd;

  @override
  State<_CompactDateRangePickerDialog> createState() =>
      _CompactDateRangePickerDialogState();
}

class _CompactDateRangePickerDialogState
    extends State<_CompactDateRangePickerDialog> {
  static const _navBg = Color(0xFFF0F6F2);
  static const _navBorder = Color(0xFFDDEAE0);
  static const _rangeBg = Color(0xFFE3F3E8);
  static const _outsideColor = Color(0xFF8A9A90);

  late DateTime? _start;
  late DateTime? _end;
  late DateTime _visibleMonth;
  late final ScrollController _yearScrollController;

  _CalendarView _view = _CalendarView.days;

  DateTime get _firstMonth =>
      DateTime(widget.firstDate.year, widget.firstDate.month);

  DateTime get _lastMonth =>
      DateTime(widget.lastDate.year, widget.lastDate.month);

  int get _yearCount => widget.lastDate.year - widget.firstDate.year + 1;

  @override
  void initState() {
    super.initState();

    _start = widget.initialStart;
    _end = widget.initialEnd;
    _visibleMonth = DateTime(_end!.year, _end!.month);

    final yearIndex = _end!.year - widget.firstDate.year;
    _yearScrollController = ScrollController(
      initialScrollOffset: (yearIndex ~/ 4) * 38.0,
    );
  }

  @override
  void dispose() {
    _yearScrollController.dispose();
    super.dispose();
  }

  bool _isDateInRange(DateTime date) {
    return !date.isBefore(widget.firstDate) && !date.isAfter(widget.lastDate);
  }

  bool _isInSelectedRange(DateTime date) {
    if (_start == null || _end == null) return false;
    return !date.isBefore(_start!) && !date.isAfter(_end!);
  }

  bool _isEndpoint(DateTime date) {
    return date == _start || date == _end;
  }

  bool _isMonthInRange(int year, int month) {
    final date = DateTime(year, month);
    return !date.isBefore(_firstMonth) && !date.isAfter(_lastMonth);
  }

  bool _canMoveMonth(int amount) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + amount);
    return !next.isBefore(_firstMonth) && !next.isAfter(_lastMonth);
  }

  DateTime _monthWithinRange(int year, int month) {
    final date = DateTime(year, month);

    if (date.isBefore(_firstMonth)) return _firstMonth;
    if (date.isAfter(_lastMonth)) return _lastMonth;

    return date;
  }

  void _moveMonth(int amount) {
    if (!_canMoveMonth(amount)) return;

    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + amount,
      );
    });
  }

  void _moveYear(int amount) {
    final year = _visibleMonth.year + amount;

    if (year < widget.firstDate.year || year > widget.lastDate.year) {
      return;
    }

    setState(() {
      _visibleMonth = _monthWithinRange(year, _visibleMonth.month);
    });
  }

  void _onTapDay(DateTime date, bool inMonth) {
    setState(() {
      if (_start == null || (_start != null && _end != null)) {
        _start = date;
        _end = null;
      } else if (date.isBefore(_start!)) {
        _end = _start;
        _start = date;
      } else {
        _end = date;
      }

      if (!inMonth) {
        _visibleMonth = DateTime(date.year, date.month);
      }
    });
  }

  String get _headerText {
    if (_start == null) return 'Pilih tanggal awal';
    if (_end == null) {
      return '${_formatHeader(_start!)} – ...';
    }
    if (_start == _end) {
      return _formatHeader(_start!);
    }
    return '${_formatHeader(_start!)} – ${_formatHeader(_end!)}';
  }

  @override
  Widget build(BuildContext context) {
    final canConfirm = _start != null && _end != null;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SizedBox(
          width: 340,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _headerText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.inputBorder),
                const SizedBox(height: 10),
                _buildCalendarContent(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      height: 34,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Batal',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 34,
                      child: ElevatedButton(
                        onPressed: canConfirm
                            ? () => Navigator.of(context).pop(
                                  DateTimeRange(start: _start!, end: _end!),
                                )
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Pilih',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarContent() {
    switch (_view) {
      case _CalendarView.days:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDayNavigation(),
            const SizedBox(height: 10),
            _buildWeekdays(),
            const SizedBox(height: 4),
            _buildDaysGrid(),
          ],
        );

      case _CalendarView.months:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildYearNavigation(),
            const SizedBox(height: 8),
            _buildMonthsGrid(),
          ],
        );

      case _CalendarView.years:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildYearPickerHeader(),
            const SizedBox(height: 8),
            _buildYearsGrid(),
          ],
        );
    }
  }

  Widget _buildDayNavigation() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _arrowButton(
            Icons.chevron_left,
            enabled: _canMoveMonth(-1),
            onPressed: () => _moveMonth(-1),
          ),
          Expanded(
            child: TextButton(
              onPressed: () => setState(() => _view = _CalendarView.months),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${_monthLong[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, size: 18),
                ],
              ),
            ),
          ),
          _arrowButton(
            Icons.chevron_right,
            enabled: _canMoveMonth(1),
            onPressed: () => _moveMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdays() {
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          for (final w in _weekdayShort)
            Expanded(
              child: Center(
                child: Text(
                  w,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDaysGrid() {
    final year = _visibleMonth.year;
    final month = _visibleMonth.month;

    final firstDayOffset = DateTime(year, month, 1).weekday - 1;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final rowCount = (firstDayOffset + daysInMonth + 6) ~/ 7;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rowCount * 7,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: 40,
      ),
      itemBuilder: (context, index) {
        final date = DateTime(year, month, index - firstDayOffset + 1);
        final inMonth = date.month == month;
        final enabled = _isDateInRange(date);
        final isEndpoint = _isEndpoint(date);
        final inRange = _isInSelectedRange(date);
        final isToday = date == today;

        Color bgColor;
        Color textColor;

        if (!enabled) {
          bgColor = Colors.transparent;
          textColor = AppColors.textSecondary.withValues(alpha: 0.35);
        } else if (isEndpoint) {
          bgColor = AppColors.primary;
          textColor = Colors.white;
        } else if (inRange) {
          bgColor = _rangeBg;
          textColor = AppColors.textPrimary;
        } else if (!inMonth) {
          bgColor = Colors.transparent;
          textColor = _outsideColor;
        } else {
          bgColor = Colors.transparent;
          textColor = AppColors.textPrimary;
        }

        return Center(
          child: InkWell(
            onTap: enabled ? () => _onTapDay(date, inMonth) : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
                border: isToday && !isEndpoint
                    ? Border.all(color: AppColors.textPrimary, width: 1.6)
                    : null,
              ),
              child: Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isEndpoint || inRange || isToday
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildYearNavigation() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _arrowButton(
            Icons.chevron_left,
            enabled: _visibleMonth.year > widget.firstDate.year,
            onPressed: () => _moveYear(-1),
          ),
          Expanded(
            child: TextButton(
              onPressed: () => setState(() => _view = _CalendarView.years),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                '${_visibleMonth.year}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          _arrowButton(
            Icons.chevron_right,
            enabled: _visibleMonth.year < widget.lastDate.year,
            onPressed: () => _moveYear(1),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthsGrid() {
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 12,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 46,
      ),
      itemBuilder: (context, index) {
        final month = index + 1;
        final enabled = _isMonthInRange(_visibleMonth.year, month);
        final selected = month == _visibleMonth.month;

        return Center(
          child: InkWell(
            onTap: enabled
                ? () {
                    setState(() {
                      _visibleMonth = DateTime(_visibleMonth.year, month);
                      _view = _CalendarView.days;
                    });
                  }
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 70,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _monthShort[index],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: !enabled
                      ? AppColors.textSecondary.withValues(alpha: 0.4)
                      : selected
                          ? Colors.white
                          : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildYearPickerHeader() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _arrowButton(
            Icons.chevron_left,
            enabled: true,
            onPressed: () => setState(() => _view = _CalendarView.months),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'Pilih tahun',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildYearsGrid() {
    final rowCount = (_yearCount + 3) ~/ 4;
    final contentHeight = rowCount * 34.0 + (rowCount - 1) * 4.0;
    final height = contentHeight > 190 ? 190.0 : contentHeight;

    return SizedBox(
      height: height,
      child: GridView.builder(
        controller: _yearScrollController,
        padding: EdgeInsets.zero,
        itemCount: _yearCount,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisExtent: 34,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemBuilder: (context, index) {
          final year = widget.firstDate.year + index;
          final selected = year == _visibleMonth.year;

          return InkWell(
            onTap: () {
              setState(() {
                _visibleMonth = _monthWithinRange(year, _visibleMonth.month);
                _view = _CalendarView.months;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$year',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _arrowButton(
    IconData icon, {
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: _navBg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _navBorder),
            ),
            child: Icon(icon, size: 18, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}