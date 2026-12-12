import 'package:flutter/material.dart';

import '../../app/widgets/sakuva_ui.dart';
import 'auth_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.error,
    this.onSubmit,
    this.onNavigateToRegister,
  });

  final AuthError? error;
  final Future<void> Function(String email, String password)? onSubmit;
  final VoidCallback? onNavigateToRegister;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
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
  void didUpdateWidget(covariant LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.error != widget.error && widget.error != null) {
      _error = widget.error;
    }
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
    if ((value ?? '').isEmpty) {
      return 'Password wajib diisi.';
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
      appBar: AppBar(title: const Text('Masuk')),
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
                                    'Uangmu, Lebih Terarah.',
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Masuk untuk memantau uang saku, anggaran, dan pola pengeluaranmu.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 20),
                                  Semantics(
                                    label: 'Email',
                                    textField: true,
                                    child: TextFormField(
                                      key: const Key('login_email_field'),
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
                                      key: const Key('login_password_field'),
                                      controller: _password,
                                      enabled: !_isSubmitting,
                                      decoration: InputDecoration(
                                        labelText: 'Password',
                                        hintText: 'Masukkan password',
                                        suffixIcon: IconButton(
                                          key: const Key(
                                            'login_toggle_password_visibility',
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
                                        AutofillHints.password,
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
                                        key: const Key('login_error_banner'),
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
                                    key: const Key('login_submit_button'),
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
                                        : const Text('Masuk'),
                                  ),
                                  if (widget.onNavigateToRegister != null) ...[
                                    const SizedBox(height: 8),
                                    TextButton(
                                      key: const Key(
                                        'login_to_register_button',
                                      ),
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(48, 48),
                                      ),
                                      onPressed: _isSubmitting
                                          ? null
                                          : widget.onNavigateToRegister,
                                      child: const Text(
                                        'Belum punya akun? Daftar',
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
