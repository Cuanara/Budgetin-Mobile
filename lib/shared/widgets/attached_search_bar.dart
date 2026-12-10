import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Kolom cari dengan tombol cari menyatu di kanan (kolom dan tombol sama tinggi).
/// Pencarian dijalankan saat tombol cari atau tombol "search" di keyboard ditekan.
/// Kalau teks dikosongkan, [onSearch] dipanggil dengan teks kosong (hasil kembali normal).
class AttachedSearchBar extends StatefulWidget {
  const AttachedSearchBar({
    super.key,
    required this.onSearch,
    this.hintText = 'Cari...',
    this.initialText = '',
    this.height = 44,
  });

  final ValueChanged<String> onSearch;
  final String hintText;
  final String initialText;
  final double height;

  @override
  State<AttachedSearchBar> createState() => _AttachedSearchBarState();
}

class _AttachedSearchBarState extends State<AttachedSearchBar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);
  final _focus = FocusNode();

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
    setState(() {}); // memunculkan / menyembunyikan tombol hapus (x)
    if (value.isEmpty) widget.onSearch('');
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.height / 2;

    return Container(
      height: widget.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.primary, width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.only(left: radius, right: 4),
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            InkWell(
              onTap: _clear,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
              ),
            ),
          Material(
            color: AppColors.primary,
            child: InkWell(
              onTap: _submit,
              child: SizedBox(
                width: 52,
                height: widget.height,
                child: const Icon(Icons.search, size: 20, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}