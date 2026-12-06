import 'package:flutter/material.dart';

/// Themed text input. Thin wrapper so every input shares behaviour
/// (labels for screen readers, error text, consistent padding).
class ChapterTextField extends StatelessWidget {
  const ChapterTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.labelAbove = false,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool enabled;

  /// `null` grows with the text.
  final int? maxLines;

  /// The height to start at, in lines, for a field that grows.
  final int? minLines;

  /// Keeps [label] above the box, so [hint] shows while the field is empty
  /// (otherwise the label sits in the box and hides it until focused).
  final bool labelAbove;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    enabled: enabled,
    maxLines: maxLines,
    minLines: minLines,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      floatingLabelBehavior: labelAbove ? FloatingLabelBehavior.always : null,
    ),
  );
}
