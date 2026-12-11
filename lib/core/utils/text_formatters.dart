import 'package:flutter/services.dart';

// Matric input: letters/digits only, always UPPERCASE.
final List<TextInputFormatter> matricInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
  _UpperCaseFormatter(),
];

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
