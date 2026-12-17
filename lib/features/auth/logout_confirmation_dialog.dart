import 'package:flutter/material.dart';

import '../../app/theme/sakuva_theme.dart';

/// Displays an accessible confirmation dialog before signing the user out.
///
/// The dialog enforces single-flight sign-out submission, prevents repeated
/// taps and double-pop issues, and surfaces sign-out errors without falsely
/// closing or claiming success.
Future<bool?> showLogoutConfirmationDialog(
  BuildContext context, {
  required Future<void> Function() onConfirmLogout,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) =>
        LogoutConfirmationDialog(onConfirmLogout: onConfirmLogout),
  );
}

class LogoutConfirmationDialog extends StatefulWidget {
  const LogoutConfirmationDialog({super.key, required this.onConfirmLogout});

  final Future<void> Function() onConfirmLogout;

  @override
  State<LogoutConfirmationDialog> createState() =>
      _LogoutConfirmationDialogState();
}

class _LogoutConfirmationDialogState extends State<LogoutConfirmationDialog> {
  bool _isSubmitting = false;
  bool _isClosing = false;
  String? _errorMessage;

  void _handleCancel() {
    if (_isSubmitting || _isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop(false);
  }

  Future<void> _handleConfirm() async {
    if (_isSubmitting || _isClosing) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.onConfirmLogout();
      if (!mounted || _isClosing) {
        return;
      }
      setState(() {
        _isClosing = true;
      });
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Gagal keluar dari sesi. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        key: const Key('logout_confirmation_dialog'),
        title: const Text('Keluar dari akun?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Apakah kamu yakin ingin keluar dari akun SAKUVA? Kamu perlu '
              'masuk kembali untuk mengakses fitur akunmu.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakuvaTheme.mutedForeground,
                height: 1.5,
              ),
            ),
            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                key: const Key('logout_dialog_error'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          TextButton(
            key: const Key('logout_dialog_cancel'),
            style: TextButton.styleFrom(minimumSize: const Size(72, 44)),
            onPressed: _isSubmitting || _isClosing ? null : _handleCancel,
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('logout_dialog_confirm'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(112, 44),
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: _isSubmitting || _isClosing ? null : _handleConfirm,
            child: _isSubmitting
                ? SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onError,
                    ),
                  )
                : const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }
}
