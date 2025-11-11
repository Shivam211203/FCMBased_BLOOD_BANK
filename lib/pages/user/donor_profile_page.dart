import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:final_cc/models/donor.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/widgets/blood_type_dropdown.dart';

class DonorProfilePage extends StatefulWidget {
  static const routeName = '/donor-profile';
  const DonorProfilePage({super.key});

  @override
  State<DonorProfilePage> createState() => _DonorProfilePageState();
}

class _DonorProfilePageState extends State<DonorProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  String? _bloodType = 'O+';
  DateTime? _lastDonationDate;
  bool _saving = false;
  Donor? _loadedDonor;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _lastDonationDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() => _lastDonationDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = fb_auth.FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      final fs = context.read<FirestoreService>();
      final donor = await fs.upsertDonorForUser(
        userId: uid,
        name: _nameController.text.trim(),
        contactInfo: _contactController.text.trim(),
        bloodType: _bloodType ?? 'O+',
        lastDonationDate: _lastDonationDate,
      );
      if (mounted) {
        setState(() => _loadedDonor = donor);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Donor profile saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = fb_auth.FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Donor Profile'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: uid == null
                ? const Text('Not signed in')
                : FutureBuilder<Donor?>(
                    future:
                        context.read<FirestoreService>().getDonorByUserId(uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          _loadedDonor == null) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final donor = _loadedDonor ?? snapshot.data;
                      if (donor != null && _loadedDonor == null) {
                        // Pre-fill controllers only once
                        _loadedDonor = donor;
                        _nameController.text = donor.name;
                        _contactController.text = donor.contactInfo;
                        _bloodType = donor.bloodType;
                        _lastDonationDate = donor.lastDonationDate;
                      }
                      return Form(
                        key: _formKey,
                        child: ListView(
                          children: [
                            Text(
                              'Keep your details up to date to help locate compatible units quickly.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _nameController,
                              decoration:
                                  const InputDecoration(labelText: 'Full name'),
                              validator: (v) =>
                                  v != null && v.isNotEmpty ? null : 'Required',
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _contactController,
                              decoration: const InputDecoration(
                                  labelText: 'Contact info (phone or email)'),
                              validator: (v) =>
                                  v != null && v.isNotEmpty ? null : 'Required',
                            ),
                            const SizedBox(height: 12),
                            BloodTypeDropdown(
                              value: _bloodType,
                              hint: 'Blood type',
                              onChanged: (v) =>
                                  setState(() => _bloodType = v ?? 'O+'),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                        labelText: 'Last donation date'),
                                    child: Text(
                                      _lastDonationDate == null
                                          ? 'Not set'
                                          : _lastDonationDate!
                                              .toLocal()
                                              .toString()
                                              .split(' ')
                                              .first,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: _pickDate,
                                  icon: const Icon(Icons.date_range),
                                  tooltip: 'Pick date',
                                )
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _saving ? null : _save,
                                child: _saving
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Text('Save profile'),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
