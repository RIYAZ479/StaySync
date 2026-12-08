import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Reusable form field for selecting dates or times via Material pickers.
class PickerFormField<T> extends StatelessWidget {
  const PickerFormField({
    super.key,
    required this.labelText,
    required this.value,
    required this.displayText,
    required this.prefixIcon,
    required this.onTap,
    this.validator,
  });

  final String labelText;
  final T? value;
  final String? displayText;
  final IconData prefixIcon;
  final VoidCallback onTap;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      key: ValueKey<Object?>(value),
      initialValue: value,
      validator: validator,
      builder: (field) {
        final hasValue = displayText != null && displayText!.isNotEmpty;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: InputDecorator(
            isEmpty: !hasValue,
            decoration: InputDecoration(
              labelText: labelText,
              prefixIcon: Icon(prefixIcon),
              errorText: field.errorText,
              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
            child: Text(
              hasValue ? displayText! : '',
              style: TextStyle(
                fontSize: 15,
                color: hasValue ? AppTheme.textColor : Colors.grey.shade500,
              ),
            ),
          ),
        );
      },
    );
  }
}
