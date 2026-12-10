import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Kolom pencarian dengan tombol cari menyatu.
/// Tombol urut ditampilkan jika [onSort] diisi.
///
/// Pencarian dijalankan saat tombol cari atau tombol Search di keyboard ditekan.
/// Jika teks dikosongkan, [onSearch] langsung dipanggil dengan teks kosong.
class SearchSortBar extends StatefulWidget {
  const SearchSortBar({
    super.key,
    required this.onSearch,
    this.onSort,
    this.hintText = 'Cari...',
    this.initialText = '',
    this.height = 44,
  });

  final ValueChanged<String> onSearch;

  /// Jika null, tombol urut tidak ditampilkan.
  final VoidCallback? onSort;

  final String hintText;
  final String initialText;
  final double height;

  @override
  State<SearchSortBar> createState() => _SearchSortBarState();
}

class _SearchSortBarState extends State<SearchSortBar> {
  static const double _buttonWidth = 52;

  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );

  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onSearch(_controller.text.trim());
    _focus.unfocus();
  }

  void _onChanged(String value) {
    setState(() {});

    if (value.isEmpty) {
      widget.onSearch('');
    }
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height;
    final radius = height / 2;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: AppColors.primary,
                  width: 1.2,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _focus.requestFocus,
                      child: Padding(
                        padding: EdgeInsets.only(left: radius),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextField(
                            controller: _controller,
                            focusNode: _focus,
                            textInputAction: TextInputAction.search,
                            onChanged: _onChanged,
                            onSubmitted: (_) => _submit(),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: widget.hintText,
                              hintStyle: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              isCollapsed: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_controller.text.isNotEmpty)
                    InkWell(
                      onTap: _clear,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Center(
                          child: Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  Material(
                    color: AppColors.primary,
                    child: InkWell(
                      onTap: _submit,
                      child: const SizedBox(
                        width: _buttonWidth,
                        child: Center(
                          child: Icon(
                            Icons.search,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.onSort != null) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: _buttonWidth,
              child: Material(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(radius),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onSort,
                  child: const Center(
                    child: Icon(
                      Icons.swap_vert,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}