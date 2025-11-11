import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/services/auth_service.dart';
import 'package:final_cc/pages/auth/register_page.dart';
import 'package:final_cc/models/app_user.dart';
import 'package:final_cc/pages/auth/role_select_page.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/pages/admin/admin_dashboard_page.dart';
import 'package:final_cc/pages/user/home_user_page.dart';

class LoginPage extends StatefulWidget {
  static const routeName = '/login';
  final UserRole? targetRole;
  const LoginPage({super.key, this.targetRole});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthService>().signInWithEmail(
            _emailController.text.trim(),
            _passwordController.text,
          );
      // After successful sign-in, route based on saved user role
      final fs = context.read<FirestoreService>();
      final fbUser = context.read<AuthService>().currentUser;
      if (fbUser != null) {
        final appUser = await fs.getOrCreateUser(fbUser);
        if (!mounted) return;
        if (appUser == null) {
          // Fall back to role selection if user doc missing
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const RoleSelectionPage()),
            (route) => false,
          );
        } else {
          switch (appUser.role) {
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
        }
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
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
        title: Text(roleLabel == null ? 'Login' : 'Login as $roleLabel'),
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
                      onPressed: _loading ? null : _login,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Sign In'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              RegisterPage(targetRole: widget.targetRole),
                        ),
                      );
                    },
                    child: const Text('Create account'),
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
