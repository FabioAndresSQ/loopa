import 'package:flutter/material.dart';

/// Selector reutilizable de ciudades principales de Colombia con soporte
/// para conservar o ingresar una ciudad personalizada cuando ya viene del CRM.
class LoopaCityPickerField extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String labelText;

  const LoopaCityPickerField({
    super.key,
    required this.initialValue,
    required this.onChanged,
    this.labelText = 'Ciudad',
  });

  static const List<String> colombiaCities = [
    'Bogotá D.C.',
    'Medellín',
    'Cali',
    'Barranquilla',
    'Cartagena',
    'Bucaramanga',
    'Pereira',
    'Santa Marta',
    'Cúcuta',
    'Ibagué',
    'Manizales',
    'Villavicencio',
    'Neiva',
    'Armenia',
    'Pasto',
    'Montería',
    'Popayán',
    'Valledupar',
    'Sincelejo',
    'Tunja',
    'Riohacha',
    'Yopal',
    'Florencia',
    'Quibdó',
    'Sogamoso',
    'Duitama',
    'Envigado',
    'Itagüí',
    'Bello',
    'Soacha',
    'Chía',
    'Palmira',
    'Buenaventura',
    'Girardot',
    'Barrancabermeja',
    'Tuluá',
  ];

  @override
  State<LoopaCityPickerField> createState() => _LoopaCityPickerFieldState();
}

class _LoopaCityPickerFieldState extends State<LoopaCityPickerField> {
  static const String _otherKey = '__otra__';
  late String _selectedOption;
  late final TextEditingController _customCtrl;

  String _matchPreset(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final normalized = trimmed.toLowerCase();
    for (final c in LoopaCityPickerField.colombiaCities) {
      if (c.toLowerCase() == normalized) return c;
    }
    if (normalized == 'bogota' || normalized == 'bogotá') return 'Bogotá D.C.';
    if (normalized == 'medellin') return 'Medellín';
    if (normalized == 'cucuta') return 'Cúcuta';
    if (normalized == 'ibague') return 'Ibagué';
    if (normalized == 'monteria') return 'Montería';
    if (normalized == 'popayan') return 'Popayán';
    if (normalized == 'quibdo') return 'Quibdó';
    if (normalized == 'chia') return 'Chía';
    if (normalized == 'tulua') return 'Tuluá';
    return _otherKey;
  }

  @override
  void initState() {
    super.initState();
    final matched = _matchPreset(widget.initialValue);
    _selectedOption = matched;
    _customCtrl = TextEditingController(
      text: matched == _otherKey ? widget.initialValue.trim() : '',
    );
  }

  @override
  void didUpdateWidget(covariant LoopaCityPickerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      final matched = _matchPreset(widget.initialValue);
      _selectedOption = matched;
      if (matched == _otherKey) {
        _customCtrl.text = widget.initialValue.trim();
      } else {
        _customCtrl.clear();
      }
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedOption,
          isExpanded: true,
          decoration: InputDecoration(labelText: widget.labelText),
          items: [
            const DropdownMenuItem(value: '', child: Text('Seleccionar ciudad...')),
            ...LoopaCityPickerField.colombiaCities.map(
              (c) => DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis),
              ),
            ),
            const DropdownMenuItem(value: _otherKey, child: Text('Otra ciudad (escribir)...')),
          ],
          onChanged: (val) {
            final next = val ?? '';
            setState(() => _selectedOption = next);
            if (next == _otherKey) {
              widget.onChanged(_customCtrl.text.trim());
            } else {
              widget.onChanged(next);
            }
          },
        ),
        if (_selectedOption == _otherKey) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _customCtrl,
            onChanged: (v) => widget.onChanged(v.trim()),
            decoration: const InputDecoration(
              labelText: 'Especificar otra ciudad / municipio',
              hintText: 'Ej. Rionegro, Fusagasugá...',
            ),
          ),
        ],
      ],
    );
  }
}
