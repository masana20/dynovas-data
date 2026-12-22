import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/app_spacing.dart';

/// Single selectable option displayed inside [showOptionBottomSheet].
class BottomSheetOption<T> {
  const BottomSheetOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.badge,
    this.trailingText,
    this.leading,
  });

  final T value;
  final String title;
  final String? subtitle;
  final String? badge;
  final String? trailingText;
  final Widget? leading;
}

/// Shows a polished, Dynovas-branded modal bottom sheet for picking one option
/// from [options]. Supports optional live search when [enableSearch] is true.
Future<T?> showOptionBottomSheet<T>({
  required BuildContext context,
  required String title,
  required List<BottomSheetOption<T>> options,
  T? selectedValue,
  String? subtitle,
  bool enableSearch = false,
  String searchHint = 'Search options...',
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _OptionBottomSheetBody<T>(
      title: title,
      subtitle: subtitle,
      options: options,
      selectedValue: selectedValue,
      enableSearch: enableSearch,
      searchHint: searchHint,
    ),
  );
}

class _OptionBottomSheetBody<T> extends StatefulWidget {
  const _OptionBottomSheetBody({
    required this.title,
    required this.options,
    this.subtitle,
    this.selectedValue,
    required this.enableSearch,
    required this.searchHint,
  });

  final String title;
  final String? subtitle;
  final List<BottomSheetOption<T>> options;
  final T? selectedValue;
  final bool enableSearch;
  final String searchHint;

  @override
  State<_OptionBottomSheetBody<T>> createState() =>
      _OptionBottomSheetBodyState<T>();
}

class _OptionBottomSheetBodyState<T> extends State<_OptionBottomSheetBody<T>> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BottomSheetOption<T>> get _filteredOptions {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.options;
    return widget.options.where((opt) {
      return opt.title.toLowerCase().contains(q) ||
          (opt.subtitle?.toLowerCase().contains(q) ?? false) ||
          (opt.badge?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredOptions;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.rs(20),
              context.rs(12),
              context.rs(20),
              context.rs(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.warmBorder,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                SizedBox(height: context.rs(14)),

                // Header row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: AppTextStyles.titleLarge(context),
                          ),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              widget.subtitle!,
                              style: AppTextStyles.bodySmall(context),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.warmCream,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),

                if (widget.enableSearch) ...[
                  SizedBox(height: context.rs(14)),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.richMahogany,
                        size: 20,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],

                SizedBox(height: context.rs(14)),

                if (filtered.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: context.rs(24)),
                    child: Center(
                      child: Text(
                        'No matching options found.',
                        style: AppTextStyles.bodyMedium(
                          context,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          SizedBox(height: context.rs(10)),
                      itemBuilder: (context, index) {
                        final opt = filtered[index];
                        final isSelected = opt.value == widget.selectedValue;
                        return InkWell(
                          onTap: () => Navigator.of(context).pop(opt.value),
                          borderRadius: BorderRadius.circular(16),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rs(14),
                              vertical: context.rs(13),
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.warmContainer.withValues(
                                      alpha: 0.78,
                                    )
                                  : AppColors.warmCream.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.richMahogany
                                    : AppColors.warmBorder,
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                if (opt.leading != null) ...[
                                  opt.leading!,
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            opt.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.titleSmall(
                                              context,
                                              color: isSelected
                                                  ? AppColors.richMahogany
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                          if (opt.badge != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? AppColors.richMahogany
                                                    : AppColors.warmCaramel
                                                          .withValues(
                                                            alpha: 0.24,
                                                          ),
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                opt.badge!,
                                                style: AppTextStyles.badge(
                                                  context,
                                                  color: isSelected
                                                      ? AppColors.pureWhite
                                                      : AppColors.darkChocolate,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (opt.subtitle != null) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          opt.subtitle!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.bodySmall(
                                            context,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (opt.trailingText != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    opt.trailingText!,
                                    style: AppTextStyles.price(
                                      context,
                                      baseSize: 14,
                                      color: AppColors.ctaCopper,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 10),
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: isSelected
                                      ? AppColors.richMahogany
                                      : AppColors.warmBorder,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Drop-in replacement for [DropdownButtonFormField] that opens a
/// [showOptionBottomSheet] instead of a native popup dropdown menu.
class BottomSheetPickerField<T> extends StatelessWidget {
  const BottomSheetPickerField({
    super.key,
    required this.value,
    required this.options,
    required this.sheetTitle,
    required this.onChanged,
    this.sheetSubtitle,
    this.hintText = 'Select an option',
    this.prefixIcon,
    this.enableSearch = false,
    this.searchHint = 'Search options...',
  });

  final T? value;
  final List<BottomSheetOption<T>> options;
  final String sheetTitle;
  final String? sheetSubtitle;
  final String hintText;
  final IconData? prefixIcon;
  final bool enableSearch;
  final String searchHint;
  final ValueChanged<T> onChanged;

  BottomSheetOption<T>? get _selectedOption {
    if (value == null) return null;
    for (final opt in options) {
      if (opt.value == value) return opt;
    }
    return null;
  }

  Future<void> _openPicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showOptionBottomSheet<T>(
      context: context,
      title: sheetTitle,
      subtitle: sheetSubtitle,
      options: options,
      selectedValue: value,
      enableSearch: enableSearch,
      searchHint: searchHint,
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedOption;

    return Material(
      color: const Color(0xFFFAFAFA),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _openPicker(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(14),
            vertical: context.rs(13),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.hairlineBorder),
          ),
          child: Row(
            children: [
              if (selected?.leading != null) ...[
                selected!.leading!,
                const SizedBox(width: 12),
              ] else if (prefixIcon != null) ...[
                Icon(prefixIcon, color: AppColors.richMahogany, size: 22),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selected?.title ?? hintText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: selected != null
                          ? AppTextStyles.titleSmall(context)
                          : AppTextStyles.bodyMedium(
                              context,
                              color: AppColors.textSecondary,
                            ),
                    ),
                    if (selected?.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        selected!.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall(context),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected?.badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warmContainer,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    selected!.badge!,
                    style: AppTextStyles.badge(
                      context,
                      color: AppColors.richMahogany,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.richMahogany,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
