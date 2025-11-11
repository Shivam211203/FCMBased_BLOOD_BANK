import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/models/blood_stock.dart';
import 'package:final_cc/services/firestore_service.dart';

class StockDashboardPage extends StatelessWidget {
  const StockDashboardPage({super.key});

  Future<bool> _confirmDelete(BuildContext context, BloodStock s) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete stock?'),
            content: Text(
              'Delete ${s.quantity} unit(s) of ${s.bloodType} '
              'expiring on ${s.expiryDate.toLocal().toString().split(' ').first}?',
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              FilledButton.tonal(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete')),
            ],
          ),
        ) ??
        false;
  }

  Map<String, int> _groupByType(List<BloodStock> items) {
    final map = <String, int>{};
    for (final s in items) {
      if (s.status == BloodUnitStatus.expired) continue; // defensive
      if (s.quantity <= 0) continue; // defensive
      map[s.bloodType] = (map[s.bloodType] ?? 0) + s.quantity;
    }
    return map;
  }

  bool _isNearExpiry(BloodStock s) {
    if (s.status != BloodUnitStatus.available) return false; // only active
    if (s.quantity <= 0) return false;
    final days = s.expiryDate.difference(DateTime.now()).inDays;
    return days >= 0 && days <= 7;
  }

  Future<void> _deleteWithUndo(
    BuildContext context, {
    required FirestoreService fs,
    required BloodStock stock,
  }) async {
    final scaffold = ScaffoldMessenger.of(context);
    final backup = stock;

    try {
      await fs.deleteStock(stock.id);

      scaffold.clearSnackBars();
      scaffold.showSnackBar(
        SnackBar(
          content:
              Text('Deleted ${stock.bloodType} • ${stock.quantity} unit(s)'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () async {
              try {
                await fs.restoreStock(backup); // same doc id
                scaffold
                    .showSnackBar(const SnackBar(content: Text('Restored')));
              } catch (e) {
                scaffold.showSnackBar(
                    SnackBar(content: Text('Failed to restore: $e')));
              }
            },
          ),
        ),
      );
    } catch (e) {
      scaffold.showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Stock Overview')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: StreamBuilder<List<BloodStock>>(
          stream: fs.stockStream(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.error_outline, color: Colors.red, size: 32),
                      SizedBox(height: 8),
                      Text('Failed to load stock overview'),
                    ],
                  ),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final all = (snapshot.data ?? const <BloodStock>[]).toList();
            final active =
                all.where((s) => s.status != BloodUnitStatus.expired).toList();

            // 1) By blood type (summary)
            final grouped = _groupByType(active);
            final types = grouped.keys.toList()..sort();

            // 2) All supplies (swipe to delete) — earliest expiry first
            final allSupplies = active.toList()
              ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

            // 3) Near expiry (no delete)
            final nearExpiry = active.where(_isNearExpiry).toList()
              ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

            return ListView(
              children: [
                // (1) By Blood Type
                Card(
                  elevation: 1.5,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('By Blood Type',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 12),
                        if (types.isEmpty)
                          const Text('No active stock',
                              style: TextStyle(color: Colors.black54))
                        else
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              for (final t in types)
                                Chip(
                                  label: Text('$t: ${grouped[t]} units'),
                                  avatar: const Icon(Icons.bloodtype, size: 18),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // (2) All Supplies (swipe-to-delete)
                Card(
                  elevation: 1.5,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('All Supplies',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        if (allSupplies.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            child: Text('No stock available',
                                style: TextStyle(color: Colors.black54)),
                          )
                        else
                          ...allSupplies.map((s) {
                            final date = s.expiryDate
                                .toLocal()
                                .toString()
                                .split(' ')
                                .first;
                            return Dismissible(
                              key: ValueKey('all_${s.id}'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                color: Colors.red.shade400,
                                child: const Icon(Icons.delete,
                                    color: Colors.white),
                              ),
                              secondaryBackground: Container(
                                // for endToStart clarity
                                alignment: Alignment.centerRight,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                color: Colors.red.shade400,
                                child: const Icon(Icons.delete,
                                    color: Colors.white),
                              ),
                              confirmDismiss: (_) async {
                                // 1) Ask user
                                final ok = await _confirmDelete(context, s);
                                if (!ok) return false;

                                // 2) Try to delete first
                                try {
                                  await fs.deleteStock(
                                      s.id); // MUST succeed, or don’t dismiss
                                  return true; // allow the tile to slide away
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text('Delete failed: $e')),
                                  );
                                  return false; // keep the tile if delete failed
                                }
                              },
                              onDismissed: (_) {
                                // 3) Show UNDO (we already deleted above)
                                final scaffold = ScaffoldMessenger.of(context);
                                scaffold.clearSnackBars();
                                scaffold.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Deleted ${s.bloodType} • ${s.quantity} unit(s)'),
                                    action: SnackBarAction(
                                      label: 'UNDO',
                                      onPressed: () async {
                                        try {
                                          await fs.restoreStock(
                                              s); // same doc id -> counts update correctly
                                          scaffold.showSnackBar(const SnackBar(
                                              content: Text('Restored')));
                                        } catch (e) {
                                          scaffold.showSnackBar(SnackBar(
                                              content: Text(
                                                  'Failed to restore: $e')));
                                        }
                                      },
                                    ),
                                  ),
                                );
                              },
                              child: ListTile(
                                leading: const Icon(Icons.bloodtype,
                                    color: Colors.redAccent),
                                title: Text(
                                    '${s.bloodType} • ${s.quantity} unit(s)'),
                                subtitle: Text(
                                    'Expires on ${s.expiryDate.toLocal().toString().split(' ').first}'),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // (3) Near Expiry (≤ 7 days) — NO delete here
                Card(
                  elevation: 1.5,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.warning, color: Colors.orange),
                            const SizedBox(width: 8),
                            Text('Near Expiry (≤ 7 days)',
                                style: Theme.of(context).textTheme.titleMedium),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (nearExpiry.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            child: Text('No near-expiry units',
                                style: TextStyle(color: Colors.black54)),
                          )
                        else
                          ...nearExpiry.map((s) {
                            final date = s.expiryDate
                                .toLocal()
                                .toString()
                                .split(' ')
                                .first;
                            final daysLeft = s.expiryDate
                                .difference(DateTime.now())
                                .inDays
                                .clamp(0, 999);
                            return ListTile(
                              leading: const Icon(Icons.bloodtype,
                                  color: Colors.orange),
                              title: Text(
                                  '${s.bloodType} • ${s.quantity} unit(s)'),
                              subtitle:
                                  Text('Expires $date ($daysLeft day(s) left)'),
                              // intentionally no trailing menu and no Dismissible
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
