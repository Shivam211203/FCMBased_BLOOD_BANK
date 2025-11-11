import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/models/blood_stock.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/widgets/blood_type_dropdown.dart';

class StockEntryPage extends StatefulWidget {
  const StockEntryPage({super.key});

  @override
  State<StockEntryPage> createState() => _StockEntryPageState();
}

class _StockEntryPageState extends State<StockEntryPage> {
  final _formKey = GlobalKey<FormState>();
  String _bloodType = 'O+';
  final _quantityController = TextEditingController(text: '1');
  DateTime _collectionDate = DateTime.now();
  int _shelfLifeDays = 42; // default RBC
  bool _submitting = false;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  DateTime get _expiryDate =>
      _collectionDate.add(Duration(days: _shelfLifeDays));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final stock = BloodStock(
        id: '',
        bloodType: _bloodType,
        quantity: int.tryParse(_quantityController.text) ?? 1,
        collectionDate: _collectionDate,
        expiryDate: _expiryDate,
        donorId: null,
        status: BloodUnitStatus.available,
      );
      await context.read<FirestoreService>().addBloodStock(stock);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Blood stock entry saved')));
        _formKey.currentState!.reset();
        setState(() {
          _bloodType = 'O+';
          _quantityController.text = '1';
          _collectionDate = DateTime.now();
          _shelfLifeDays = 42;
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add Blood Stock',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  BloodTypeDropdown(
                    value: _bloodType,
                    onChanged: (v) => setState(() => _bloodType = v ?? 'O+'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _quantityController,
                    decoration:
                        const InputDecoration(labelText: 'Quantity (units)'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Enter a valid number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: InputDecorator(
                        decoration:
                            const InputDecoration(labelText: 'Collection date'),
                        child: Text(_collectionDate
                            .toLocal()
                            .toString()
                            .split(' ')
                            .first),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.date_range),
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime(now.year - 1),
                          lastDate: now,
                          initialDate: _collectionDate,
                        );
                        if (picked != null) {
                          setState(() => _collectionDate = picked);
                        }
                      },
                    )
                  ]),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _shelfLifeDays,
                    decoration: const InputDecoration(
                        labelText: 'Component (shelf life)'),
                    items: const [
                      DropdownMenuItem(
                          value: 42, child: Text('Red Blood Cells (42 days)')),
                      DropdownMenuItem(
                          value: 5, child: Text('Platelets (5 days)')),
                      DropdownMenuItem(
                          value: 365, child: Text('Plasma (1 year frozen)')),
                    ],
                    onChanged: (v) => setState(() => _shelfLifeDays = v ?? 42),
                  ),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Expiry date'),
                    child:
                        Text(_expiryDate.toLocal().toString().split(' ').first),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.inventory_2),
                      label: const Text('Save Stock Entry'),
                      onPressed: _submitting ? null : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
