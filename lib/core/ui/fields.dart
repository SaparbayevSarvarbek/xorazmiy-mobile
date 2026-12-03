import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import 'ext.dart';

/// Matn maydoni: iOS — to'ldirilgan 52px (yorliq ustida), Android — M3 outlined (yorliq chegarada).
///
/// DEC-22: xato matni maydon ostida yozilmaydi — [invalid] faqat qizil chegara beradi, matn snackbarda.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.obscure = false,
    this.prefixText,
    this.maxLines = 1,
    this.minLines,
    this.invalid = false,
    this.autofillHints,
    this.inputFormatters,
    this.autofocus = false,
    this.enabled = true,
    this.maxLength,
    this.helper,
    this.textCapitalization = TextCapitalization.none,
    this.focusNode,
  });

  final TextEditingController? controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool obscure;
  final String? prefixText;
  final int maxLines;
  final int? minLines;
  final bool invalid;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final bool enabled;
  final int? maxLength;
  final String? helper;
  final TextCapitalization textCapitalization;
  final FocusNode? focusNode;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final ios = context.ios;
    final c = context.c;
    final field = TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      obscureText: widget.obscure && _hidden,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      minLines: widget.minLines,
      autofillHints: widget.autofillHints,
      inputFormatters: widget.inputFormatters,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      maxLength: widget.maxLength,
      textCapitalization: widget.textCapitalization,
      style: context.ty.body.copyWith(color: c.label),
      decoration: InputDecoration(
        labelText: ios ? null : widget.label,
        hintText: widget.hint,
        prefixText: widget.prefixText,
        prefixStyle: context.ty.body.copyWith(color: c.label2),
        errorText: widget.invalid ? '' : null,
        counterText: '',
        helperText: ios ? null : widget.helper,
        helperStyle: context.ty.foot.copyWith(color: c.label3),
        suffixIcon: widget.obscure
            ? IconButton(
                tooltip: _hidden ? L.tr("Ko'rsatish", 'Показать') : L.tr('Yashirish', 'Скрыть'),
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: c.label3),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
      ),
    );
    if (!ios) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(widget.label, style: context.ty.foot.copyWith(color: c.label2, fontWeight: FontWeight.w500)),
        ),
        field,
        if (widget.helper != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(widget.helper!, style: context.ty.foot.copyWith(color: c.label3)),
          ),
      ],
    );
  }
}

/// Telefon raqami maskasi: "90 123 45 67" (9 raqam).
class PhoneMaskFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('998') && d.length > 9) d = d.substring(3);
    if (d.length > 9) d = d.substring(0, 9);
    final parts = <String>[
      if (d.isNotEmpty) d.substring(0, d.length.clamp(0, 2)),
      if (d.length > 2) d.substring(2, d.length.clamp(2, 5)),
      if (d.length > 5) d.substring(5, d.length.clamp(5, 7)),
      if (d.length > 7) d.substring(7),
    ];
    final text = parts.join(' ');
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Pul summasi: faqat raqamlar, minglik bo'shliq bilan.
class MoneyFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) return const TextEditingValue();
    final n = int.parse(d.length > 12 ? d.substring(0, 12) : d).toString();
    final b = StringBuffer();
    for (var i = 0; i < n.length; i++) {
      if (i > 0 && (n.length - i) % 3 == 0) b.write(' ');
      b.write(n[i]);
    }
    final text = b.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }

  static int parse(String text) => int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;
}
