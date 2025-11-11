import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

class DonatePage extends StatefulWidget {
  static const routeName = '/donate';
  const DonatePage({super.key});

  @override
  State<DonatePage> createState() => _DonatePageState();
}

class _DonatePageState extends State<DonatePage> {
  final _formKey = GlobalKey<FormState>();
  final _centerCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  final _bloodTypes = const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  String? _bloodType;
  DateTime? _date;
  TimeOfDay? _time;
  bool _agree = false;
  bool _submitting = false;

  @override
  void dispose() {
    _centerCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 120)),
      initialDate: _date ?? now,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final uid = fb_auth.FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be signed in to donate.')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_date == null || _time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose date and time.')),
      );
      return;
    }
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm eligibility.')),
      );
      return;
    }

    final scheduledDateTime = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );

    setState(() => _submitting = true);
    try {
      await FirebaseFirestore.instance.collection('donations').add({
        'uid': uid,
        'bloodType': _bloodType,
        'center': _centerCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'scheduledAt': Timestamp.fromDate(scheduledDateTime),
        'status': 'pending', // pending -> approved -> completed/cancelled
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Donation scheduled — we\'ll confirm soon!')),
      );
      Navigator.pop(context); // go back to home
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to schedule: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = _date == null
        ? 'Pick date'
        : '${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}';
    final timeLabel = _time == null ? 'Pick time' : _time!.format(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Donate Blood')),
      body: AbsorbPointer(
        absorbing: _submitting,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                Text('Schedule a donation',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),

                // Blood type
                DropdownButtonFormField<String>(
                  value: _bloodType,
                  items: _bloodTypes
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  decoration: const InputDecoration(
                    labelText: 'Blood type',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _bloodType = v),
                  validator: (v) => v == null ? 'Select blood type' : null,
                ),
                const SizedBox(height: 12),

                // Center
                TextFormField(
                  controller: _centerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Donation center / hospital',
                    hintText: 'e.g., City Blood Center, Main Branch',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a center' : null,
                ),
                const SizedBox(height: 12),

                // Date & time pickers
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(dateLabel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.access_time),
                        label: Text(timeLabel),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Notes
                TextFormField(
                  controller: _notesCtrl,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Any health notes or preferences…',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // Eligibility confirm
                CheckboxListTile(
                  value: _agree,
                  onChanged: (v) => setState(() => _agree = v ?? false),
                  title: const Text(
                      'I confirm I am eligible to donate (healthy, adequate gap since last donation, etc.).'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 12),

                // Submit
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirm donation'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
