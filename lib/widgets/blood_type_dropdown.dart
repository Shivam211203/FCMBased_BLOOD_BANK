import 'package:flutter/material.dart';

class BloodTypeDropdown extends StatelessWidget {
  final String? value;
  final String? hint;
  final bool allowNull;
  final void Function(String?)? onChanged;
  const BloodTypeDropdown({
    super.key,
    required this.value,
    this.hint,
    this.onChanged,
    this.allowNull = false,
  });

  static const types = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      initialValue: allowNull ? value : (value ?? 'O+'),
      decoration: InputDecoration(labelText: hint ?? 'Blood type'),
      items: [
        if (allowNull)
          const DropdownMenuItem<String?>(
            value: null,
            child: Text('Any'),
          ),
        ...types
            .map((t) => DropdownMenuItem<String?>(value: t, child: Text(t))),
      ],
      onChanged: onChanged,
    );
  }
}
