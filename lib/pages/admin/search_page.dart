import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/models/blood_stock.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/widgets/blood_type_dropdown.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String? _bloodType;

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Search Stock',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: BloodTypeDropdown(
                  value: _bloodType,
                  hint: 'Select blood type',
                  onChanged: (v) => setState(() => _bloodType = v),
                  allowNull: true,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => setState(() => _bloodType = null),
                icon: const Icon(Icons.clear),
                label: const Text('Reset'),
              )
            ]),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<BloodStock>>(
                stream: fs.stockStream(bloodType: _bloodType),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.error_outline, color: Colors.red),
                            SizedBox(height: 8),
                            Text('Failed to load stock'),
                          ],
                        ),
                      ),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final results = (snapshot.data ?? const <BloodStock>[])
                      .where((s) => s.status != BloodUnitStatus.expired)
                      .toList();
                  if (results.isEmpty) {
                    return const Center(child: Text('No stock entries found'));
                  }
                  return ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final s = results[i];
                      final statusIcon = s.status == BloodUnitStatus.available
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : s.status == BloodUnitStatus.reserved
                              ? const Icon(Icons.lock_clock,
                                  color: Colors.orange)
                              : const Icon(Icons.cancel, color: Colors.red);
                      return ListTile(
                        leading: statusIcon,
                        title: Text('${s.bloodType} • ${s.quantity} units'),
                        subtitle: Text(
                            'Expires on ${s.expiryDate.toLocal().toString().split(' ').first}'),
                      );
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}
