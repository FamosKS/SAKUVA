import 'package:flutter/material.dart';

import '../../app/widgets/sakuva_ui.dart';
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
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  AuthError? _error;
  bool _isSubmitting = false;
  bool _obscurePassword = true;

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

  String? _validateEmail(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!trimmed.contains('@') || !trimmed.contains('.')) {
      return 'Masukkan format email yang valid.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final String raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password wajib diisi.';
    }
    if (raw.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit?.call(_email.text.trim(), _password.text);
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _error = null;
        });
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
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
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: AutofillGroup(
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SakuvaBrandMark(
                                    showWordmark: true,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Mulai atur uang sakumu.',
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Buat akun untuk mencatat pemasukan, pengeluaran, dan anggaran secara rapi.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 20),
                                  Semantics(
                                    label: 'Email',
                                    textField: true,
                                    child: TextFormField(
                                      key: const Key('register_email_field'),
                                      controller: _email,
                                      enabled: !_isSubmitting,
                                      decoration: const InputDecoration(
                                        labelText: 'Email',
                                        hintText: 'nama@contoh.com',
                                      ),
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const <String>[
                                        AutofillHints.email,
                                      ],
                                      validator: _validateEmail,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Semantics(
                                    label: 'Password',
                                    textField: true,
                                    obscured: _obscurePassword,
                                    child: TextFormField(
                                      key: const Key('register_password_field'),
                                      controller: _password,
                                      enabled: !_isSubmitting,
                                      decoration: InputDecoration(
                                        labelText: 'Password',
                                        hintText: 'Minimal 6 karakter',
                                        suffixIcon: IconButton(
                                          key: const Key(
                                            'register_toggle_password_visibility',
                                          ),
                                          tooltip: _obscurePassword
                                              ? 'Tampilkan password'
                                              : 'Sembunyikan password',
                                          constraints: const BoxConstraints(
                                            minWidth: 44,
                                            minHeight: 44,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscurePassword =
                                                  !_obscurePassword;
                                            });
                                          },
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                        ),
                                      ),
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const <String>[
                                        AutofillHints.newPassword,
                                      ],
                                      validator: _validatePassword,
                                      onFieldSubmitted: (_) => _submit(),
                                    ),
                                  ),
                                  if (_error != null) ...[
                                    const SizedBox(height: 12),
                                    Semantics(
                                      liveRegion: true,
                                      child: Container(
                                        key: const Key('register_error_banner'),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: colorScheme.errorContainer,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.error_outline,
                                              size: 20,
                                              color:
                                                  colorScheme.onErrorContainer,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _error!.message,
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onErrorContainer,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    key: const Key('register_submit_button'),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    onPressed: _isSubmitting ? null : _submit,
                                    child: _isSubmitting
                                        ? SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: colorScheme.onPrimary,
                                            ),
                                          )
                                        : const Text('Daftar'),
                                  ),
                                  if (widget.onNavigateToLogin != null) ...[
                                    const SizedBox(height: 8),
                                    TextButton(
                                      key: const Key(
                                        'register_to_login_button',
                                      ),
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(48, 48),
                                      ),
                                      onPressed: _isSubmitting
                                          ? null
                                          : widget.onNavigateToLogin,
                                      child: const Text(
                                        'Sudah punya akun? Masuk',
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
