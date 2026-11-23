import 'package:flutter/material.dart';

import 'auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    this.error,
    this.onSubmit,
    this.onNavigateToLogin,
  });

  final AuthError? error;
  final Future<void> Function(String email, String password)? onSubmit;
  final VoidCallback? onNavigateToLogin;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  AuthError? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.error;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await widget.onSubmit?.call(_email.text.trim(), _password.text);
      if (mounted) {
        setState(() => _error = null);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error is AuthError
            ? error
            : const AuthError(
                code: AuthErrorCode.unknownAuthFailure,
                message: 'Terjadi kesalahan autentikasi. Silakan coba lagi.',
              );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!.message),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _submit,
              child: const Text('Daftar'),
            ),
            if (widget.onNavigateToLogin != null) ...[
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: widget.onNavigateToLogin,
                child: const Text('Sudah punya akun? Masuk'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
