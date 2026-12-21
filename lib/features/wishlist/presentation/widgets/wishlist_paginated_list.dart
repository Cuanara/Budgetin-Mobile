import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wishlist.dart';
import 'wishlist_card.dart';

class WishlistPaginatedList extends StatefulWidget {
  const WishlistPaginatedList({
    super.key,
    required this.items,
    required this.onDetail,
    this.pageSize = 5,
  }) : assert(pageSize > 0);

  final List<Wishlist> items;
  final ValueChanged<Wishlist> onDetail;
  final int pageSize;

  @override
  State<WishlistPaginatedList> createState() =>
      _WishlistPaginatedListState();
}

class _WishlistPaginatedListState extends State<WishlistPaginatedList> {
  int _currentPage = 0;
  final GlobalKey _listTopKey = GlobalKey();

  int get _pageCount {
    if (widget.items.isEmpty) return 0;
    return (widget.items.length + widget.pageSize - 1) ~/ widget.pageSize;
  }

  @override
  void didUpdateWidget(covariant WishlistPaginatedList oldWidget) {
    super.didUpdateWidget(oldWidget);

    final itemsChanged = !_sameItemIds(oldWidget.items, widget.items);
    final pageSizeChanged = oldWidget.pageSize != widget.pageSize;

    if (itemsChanged || pageSizeChanged) {
      _currentPage = 0;
      return;
    }

    final count = _pageCount;

    if (count == 0) {
      _currentPage = 0;
    } else if (_currentPage >= count) {
      _currentPage = count - 1;
    }
  }

  bool _sameItemIds(List<Wishlist> first, List<Wishlist> second) {
    if (first.length != second.length) return false;

    for (var index = 0; index < first.length; index++) {
      if (first[index].id != second[index].id) return false;
    }

    return true;
  }

  void _goToPage(int page) {
    if (page < 0 || page >= _pageCount || page == _currentPage) return;

    setState(() => _currentPage = page);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetContext = _listTopKey.currentContext;
      if (targetContext == null) return;

      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        alignment: 0.08,
      );
    });
  }

  List<int> _visiblePageNumbers(int totalPages, int currentPage) {
    const maxButtons = 5;
    final buttonCount = totalPages < maxButtons ? totalPages : maxButtons;

    var start = currentPage - (buttonCount ~/ 2);
    if (start < 0) start = 0;

    if (start + buttonCount > totalPages) {
      start = totalPages - buttonCount;
    }

    return List<int>.generate(buttonCount, (index) => start + index);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Text(
          'Belum ada wishlist.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    final pageCount = _pageCount;
    final safePage = _currentPage.clamp(0, pageCount - 1).toInt();
    final start = safePage * widget.pageSize;
    final end = (start + widget.pageSize).clamp(0, widget.items.length);
    final pageItems = widget.items.sublist(start, end);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      // Mengisi ruang kosong agar pagination terdorong ke bawah.
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              key: _listTopKey,
              height: 1,
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              child: Column(
                key: ValueKey<int>(safePage),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < pageItems.length; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: index == pageItems.length - 1 ? 0 : 12,
                      ),
                      child: WishlistCard(
                        item: pageItems[index],
                        onDetail: () => widget.onDetail(pageItems[index]),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),

        // Tetap tampil untuk daftar 1–2 item.
        // Jika hanya ada satu halaman, angka 1 tampil dan panah nonaktif.
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _WishlistPageControls(
            currentPage: safePage,
            pages: _visiblePageNumbers(pageCount, safePage),
            onPrevious: () => _goToPage(safePage - 1),
            onNext: () => _goToPage(safePage + 1),
            onSelectPage: _goToPage,
          ),
        ),
      ],
    );
  }
}

class _WishlistPageControls extends StatelessWidget {
  const _WishlistPageControls({
    required this.currentPage,
    required this.pages,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectPage,
  });

  final int currentPage;
  final List<int> pages;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _PageArrow(
          icon: Icons.chevron_left_rounded,
          enabled: currentPage > 0,
          onTap: onPrevious,
        ),
        const SizedBox(width: 4),
        for (final page in pages) ...[
          _PageNumberButton(
            number: page + 1,
            selected: page == currentPage,
            onTap: () => onSelectPage(page),
          ),
          const SizedBox(width: 4),
        ],
        _PageArrow(
          icon: Icons.chevron_right_rounded,
          enabled: currentPage < pages.last,
          onTap: onNext,
        ),
      ],
    );
  }
}

class _PageArrow extends StatelessWidget {
  const _PageArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 25,
      height: 30,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: const CircleBorder(),
          child: Icon(
            icon,
            size: 20,
            color: enabled ? AppColors.primary : const Color(0xFF9CB2A8),
          ),
        ),
      ),
    );
  }
}

class _PageNumberButton extends StatelessWidget {
  const _PageNumberButton({
    required this.number,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 27,
      height: 27,
      child: Material(
        color: selected ? AppColors.primary : const Color(0xFFB8CDC3),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF315C4A),
              ),
            ),
          ),
        ),
      ),
    );
  }
}