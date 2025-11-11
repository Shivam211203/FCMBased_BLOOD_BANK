import 'package:flutter/material.dart';
import 'package:final_cc/models/app_user.dart';
import 'package:final_cc/pages/auth/login_page.dart';
import 'package:final_cc/pages/auth/register_page.dart';

class RoleSelectionPage extends StatelessWidget {
  static const routeName = '/select-role';
  const RoleSelectionPage({super.key});

  void _goToLogin(BuildContext context, UserRole role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoginPage(targetRole: role),
      ),
    );
  }

  void _goToRegister(BuildContext context, UserRole role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterPage(targetRole: role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose account type')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Welcome to Blood Bank',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                const Text('Please choose how you want to use the app.'),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _RoleCard(
                      icon: Icons.favorite,
                      title: 'Donor / User',
                      subtitle:
                          'Search blood units and manage your donor profile.',
                      onLogin: () => _goToLogin(context, UserRole.donor),
                      onRegister: () => _goToRegister(context, UserRole.donor),
                    ),
                    _RoleCard(
                      icon: Icons.admin_panel_settings,
                      title: 'Admin / Staff',
                      subtitle:
                          'Manage donors, stock, and receive expiry alerts.',
                      onLogin: () => _goToLogin(context, UserRole.admin),
                      onRegister: () => _goToRegister(context, UserRole.staff),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onLogin,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 320,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon,
                      size: 28, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
              const SizedBox(height: 8),
              Text(subtitle),
              const SizedBox(height: 16),
              Row(
                children: [
                  FilledButton.tonal(
                      onPressed: onLogin, child: const Text('Sign in')),
                  const SizedBox(width: 8),
                  TextButton(
                      onPressed: onRegister,
                      child: const Text('Create account')),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
