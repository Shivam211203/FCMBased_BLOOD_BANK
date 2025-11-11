import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/services/auth_service.dart';
import 'package:final_cc/pages/admin/stock_dashboard_page.dart';
import 'package:final_cc/pages/admin/donor_form_page.dart';
import 'package:final_cc/pages/admin/stock_entry_page.dart';
import 'package:final_cc/pages/admin/search_page.dart';
import 'package:final_cc/widgets/notification_permission_banner.dart';
import 'package:final_cc/pages/auth/role_select_page.dart';

class AdminDashboardPage extends StatefulWidget {
  static const routeName = '/admin';
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      StockDashboardPage(),
      DonorFormPage(),
      StockEntryPage(),
      SearchPage(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            onPressed: () async {
              await context.read<AuthService>().signOut();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          )
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: NotificationPermissionBanner(),
          ),
          Expanded(child: IndexedStack(index: _index, children: pages)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.person_add_outlined),
              selectedIcon: Icon(Icons.person_add),
              label: 'Donor'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Stock'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
        ],
      ),
    );
  }
}
