import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:final_cc/models/donor.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/widgets/blood_type_dropdown.dart';

class DonorFormPage extends StatefulWidget {
  const DonorFormPage({super.key});

  @override
  State<DonorFormPage> createState() => _DonorFormPageState();
}

class _DonorFormPageState extends State<DonorFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  String _bloodType = 'O+';
  DateTime? _lastDonationDate;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final uid = fb_auth.FirebaseAuth.instance.currentUser?.uid ?? '';
      final donor = Donor(
        id: '',
        name: _nameController.text.trim(),
        contactInfo: _contactController.text.trim(),
        bloodType: _bloodType,
        userId: uid,
        lastDonationDate: _lastDonationDate,
      );
      await context.read<FirestoreService>().addDonor(donor);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Donor saved')));
        _formKey.currentState!.reset();
        setState(() {
          _bloodType = 'O+';
          _lastDonationDate = null;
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
                  Text('Register Donor',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _contactController,
                    decoration: const InputDecoration(
                        labelText: 'Contact info (phone/email)'),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  BloodTypeDropdown(
                    value: _bloodType,
                    onChanged: (v) => setState(() => _bloodType = v ?? 'O+'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InputDecorator(
                          decoration: const InputDecoration(
                              labelText: 'Last donation date (optional)'),
                          child: Text(_lastDonationDate == null
                              ? 'Not set'
                              : _lastDonationDate!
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
                            firstDate: DateTime(now.year - 5),
                            lastDate: now,
                            initialDate: now,
                          );
                          if (picked != null) {
                            setState(() => _lastDonationDate = picked);
                          }
                        },
                      )
                    ],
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
                          : const Icon(Icons.save),
                      label: const Text('Save Donor'),
                      onPressed: _submitting ? null : _submit,
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
