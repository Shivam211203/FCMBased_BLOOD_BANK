import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/services/auth_service.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/models/app_user.dart';
import 'package:final_cc/pages/auth/role_select_page.dart';
import 'package:final_cc/pages/admin/admin_dashboard_page.dart';
import 'package:final_cc/pages/user/home_user_page.dart';

class RegisterPage extends StatefulWidget {
  static const routeName = '/register';
  final UserRole? targetRole;
  const RegisterPage({super.key, this.targetRole});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthService>();
      final fs = context.read<FirestoreService>();
      final cred = await auth.registerWithEmail(
        _emailController.text.trim(),
        _passwordController.text,
      );
      final fbUser = cred.user;
      if (fbUser != null) {
        // Update Firebase Auth profile with display name
        await fbUser.updateDisplayName(_nameController.text.trim());

        // Upsert user document with selected role (default to donor)
        final role = widget.targetRole ?? UserRole.donor;
        await fs.setUser(
          fbUser.uid,
          email: _emailController.text.trim(),
          displayName: _nameController.text.trim(),
          role: role,
        );

        // Auto-create or merge a minimal donor profile for donor role
        if (role == UserRole.donor) {
          await fs.upsertDonorForUser(
            userId: fbUser.uid,
            name: _nameController.text.trim(),
            contactInfo: _emailController.text.trim(),
            bloodType: 'O+',
          );
        }
      }
      if (!mounted) return;
      // Navigate directly to the correct dashboard
      final role = widget.targetRole ?? UserRole.donor;
      switch (role) {
        case UserRole.admin:
        case UserRole.staff:
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
            (route) => false,
          );
          break;
        case UserRole.donor:
        default:
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const UserHomePage()),
            (route) => false,
          );
          break;
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = switch (widget.targetRole) {
      UserRole.admin => 'Admin',
      UserRole.staff => 'Staff',
      UserRole.donor => 'Donor',
      null => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
            roleLabel == null ? 'Create account' : 'Create $roleLabel account'),
        leading: IconButton(
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
            (route) => false,
          ),
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Change role',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) =>
                        v != null && v.isNotEmpty ? null : 'Required',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v != null && v.contains('@')
                        ? null
                        : 'Enter a valid email',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: (v) => v != null && v.length >= 6
                        ? null
                        : 'Minimum 6 characters',
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _loading ? null : _register,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Create account'),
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
