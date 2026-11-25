import 'package:flutter/material.dart';

import '../../models/budget_models.dart';
import '../../services/supabase_service.dart';
import '../dashboard/dashboard_screen.dart';

class AuthScreen extends StatefulWidget {
  final BudgetProfile? draftProfile;
  final BudgetAllocation? draftAllocation;

  const AuthScreen({super.key, this.draftProfile, this.draftAllocation});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _service = SupabaseService();

  bool _isLogin = false;
  bool _isLoading = false;

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi email dan password minimal 6 karakter.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await _service.signIn(email, password);
      } else {
        await _service.signUp(email, password);
      }

      // Simpan hasil simulasi pra-login ke Supabase jika ada
      if (widget.draftProfile != null && widget.draftAllocation != null) {
        await _service.saveInitialBudgetData(
          profile: widget.draftProfile!,
          allocation: widget.draftAllocation!,
        );
      }

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal autentikasi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isLogin ? 'Masuk Akun' : 'Daftar & Simpan Budget'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (Min. 6 karakter)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_isLogin ? 'Masuk' : 'Daftar Sekarang'),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(
                _isLogin
                    ? 'Belum punya akun? Daftar & simpan simulasi'
                    : 'Sudah punya akun? Masuk di sini',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
