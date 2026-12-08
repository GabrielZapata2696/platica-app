import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo de monto: COP solo dígitos; USD con coma o punto decimal.
class CampoMonto extends StatelessWidget {
  const CampoMonto({
    super.key,
    required this.controller,
    required this.moneda,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.estilo,
    this.helperText,
  });

  final TextEditingController controller;
  final String moneda;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final TextStyle? estilo;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final usd = moneda == 'USD';
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.numberWithOptions(decimal: usd),
      textInputAction: textInputAction,
      inputFormatters: [
        usd ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')) : FilteringTextInputFormatter.digitsOnly,
      ],
      style: estilo,
      decoration: InputDecoration(
        prefixText: usd ? r'US$ ' : r'$ ',
        hintText: '0',
        helperText: helperText,
      ),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}
