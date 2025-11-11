import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:final_cc/services/auth_service.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/models/donor.dart';
import 'package:final_cc/pages/admin/search_page.dart';
import 'package:final_cc/pages/auth/role_select_page.dart';

class UserHomePage extends StatelessWidget {
  static const routeName = '/user';
  const UserHomePage({super.key});

  void _goToDonate(BuildContext context, String? uid) {
    if (uid == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
      );
      return;
    }
    Navigator.pushNamed(context, '/donate'); // ensure this route exists
  }

  @override
  Widget build(BuildContext context) {
    final uid = fb_auth.FirebaseAuth.instance.currentUser?.uid;
    final fs = context.read<FirestoreService>();

    Future<void> _refresh() async {
      // If your SearchPage/streams support manual refresh, trigger it here.
      await Future.delayed(const Duration(milliseconds: 300));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blood Bank'),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/donor-profile'),
            icon: const Icon(Icons.person),
            tooltip: 'Your profile',
          ),
          IconButton(
            onPressed: () async {
              await context.read<AuthService>().signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _goToDonate(context, uid),
        icon: const Icon(Icons.volunteer_activism),
        label: const Text('Donate Blood'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Find Blood Units (Search)
              Text('Find Blood Units',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              const Text('Search available blood units by type.'),
              const SizedBox(height: 12),
              Card(
                elevation: 1.5,
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 220),
                    child:
                        const SearchPage(), // ensure SearchPage is scroll-safe internally
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Donate CTA
              Card(
                elevation: 1.5,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.favorite, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Donate Blood',
                                style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            const Text(
                              'Schedule a donation or mark your availability to help patients in need.',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: () => _goToDonate(context, uid),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Donate'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Profile header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Your Donor Profile',
                      style: Theme.of(context).textTheme.titleLarge),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/donor-profile'),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Donor profile content
              if (uid == null)
                Card(
                  elevation: 1.5,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Not signed in'),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const RoleSelectionPage()),
                            );
                          },
                          child: const Text('Sign in to donate'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                StreamBuilder<List<Donor>>(
                  stream: fs.userDonorsStream(uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Card(
                        elevation: 1.5,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.error_outline, color: Colors.red),
                              SizedBox(height: 8),
                              Text('Failed to load donor profile'),
                            ],
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: CircularProgressIndicator(),
                      ));
                    }
                    final donors = snapshot.data ?? const <Donor>[];

                    if (donors.isEmpty) {
                      return Card(
                        elevation: 1.5,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('No donor profile yet'),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: () => Navigator.pushNamed(
                                    context, '/donor-profile'),
                                child: const Text('Create profile'),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.tonalIcon(
                                onPressed: () => _goToDonate(context, uid),
                                icon: const Icon(Icons.volunteer_activism),
                                label: const Text('Donate now'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Card(
                      elevation: 1.5,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(8),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: donors.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final d = donors[i];
                          final last = d.lastDonationDate
                                  ?.toLocal()
                                  .toString()
                                  .split(' ')
                                  .first ??
                              'No donations yet';
                          return ListTile(
                            leading: const Icon(Icons.person),
                            title: Text('${d.name} • ${d.bloodType}'),
                            subtitle: Text('Last donation: $last'),
                            trailing: OutlinedButton.icon(
                              onPressed: () => _goToDonate(context, uid),
                              icon: const Icon(Icons.volunteer_activism),
                              label: const Text('Donate'),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),

              const SizedBox(height: 100), // breathing room above FAB
            ],
          ),
        ),
      ),
    );
  }
}
