import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shared rounded search field with a live clear button.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    this.hintText = 'Search notes',
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (BuildContext context, TextEditingValue value, Widget? child) {
        return TextField(
          controller: controller,
          autofocus: autofocus,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(
              Icons.search_rounded,
              color: colors.textTertiary,
              size: 21,
            ),
            suffixIcon: value.text.isEmpty
                ? suffixIcon
                : IconButton(
                    tooltip: 'Clear',
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      color: colors.textTertiary,
                      size: 20,
                    ),
                  ),
          ),
        );
      },
    );
  }
}
