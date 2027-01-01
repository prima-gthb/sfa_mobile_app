import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../utils/format.dart';

class QtyStepper extends StatefulWidget {
  const QtyStepper({
    super.key,
    required this.controller,
    this.min = 1,
    this.label = 'Qty',
    this.enabled = true,
    this.onChanged,
    this.textFieldKey,
  });

  final TextEditingController controller;
  final double min;
  final String label;
  final bool enabled;
  final ValueChanged<double>? onChanged;
  final Key? textFieldKey;

  @override
  State<QtyStepper> createState() => _QtyStepperState();
}

class _QtyStepperState extends State<QtyStepper> {
  double _current() {
    final parsed = double.tryParse(
      widget.controller.text.trim().replaceAll(',', '.'),
    );
    return parsed ?? widget.min;
  }

  void _set(double value) {
    final next = value < widget.min ? widget.min : value;
    widget.controller.value = TextEditingValue(
      text: formatQty(next),
      selection: TextSelection.collapsed(offset: formatQty(next).length),
    );
    setState(() {});
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final current = _current();
    return Row(
      children: [
        IconButton(
          tooltip: 'Kurangi',
          onPressed: widget.enabled && current > widget.min
              ? () => _set(current - 1)
              : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Expanded(
          child: TextField(
            key: widget.textFieldKey,
            controller: widget.controller,
            enabled: widget.enabled,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: widget.label),
            onChanged: (text) {
              final parsed = double.tryParse(text.trim().replaceAll(',', '.'));
              if (parsed != null) {
                setState(() {});
                if (parsed >= widget.min) widget.onChanged?.call(parsed);
              }
            },
          ),
        ),
        IconButton(
          tooltip: 'Tambah',
          onPressed: widget.enabled ? () => _set(current + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    var text = raw.replaceAll(RegExp(r'[^0-9,]'), '');
    final commaIndex = text.indexOf(',');
    var intPart = commaIndex >= 0 ? text.substring(0, commaIndex) : text;
    var fracPart = commaIndex >= 0 ? text.substring(commaIndex + 1) : '';
    intPart = intPart.replaceAll(',', '');
    if (commaIndex >= 0) {
      fracPart = fracPart.replaceAll(',', '');
      if (fracPart.length > 2) fracPart = fracPart.substring(0, 2);
    }
    if (intPart.isEmpty && fracPart.isEmpty) {
      return const TextEditingValue();
    }
    final digits = intPart.isEmpty ? '0' : intPart;
    final formattedInt = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    final formatted = commaIndex >= 0
        ? '$formattedInt,$fracPart'
        : formattedInt;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class RupiahField extends StatelessWidget {
  const RupiahField({
    super.key,
    required this.controller,
    this.label = 'Jumlah',
    this.helperText,
    this.enabled = true,
    this.onChanged,
    this.textFieldKey,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final bool enabled;
  final ValueChanged<double?>? onChanged;
  final Key? textFieldKey;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: textFieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: const [RupiahInputFormatter()],
      decoration: InputDecoration(
        labelText: label,
        prefixText: 'Rp ',
        helperText: helperText,
      ),
      onChanged: (text) => onChanged?.call(parseRupiahInput(text)),
    );
  }
}

class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTokens.surface,
        border: Border(top: BorderSide(color: AppTokens.border)),
      ),
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 9, 12, 10),
          child: child,
        ),
      ),
    );
  }
}
