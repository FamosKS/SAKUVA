import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/register_page.dart';

void main() {
  testWidgets('register page renders confirmation requirement safely', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RegisterPage(
          error: const AuthError(
            code: AuthErrorCode.emailConfirmationRequired,
            message: 'Periksa email untuk mengonfirmasi akun.',
          ),
        ),
      ),
    );

    expect(find.text('Daftar'), findsWidgets);
    expect(
      find.text('Periksa email untuk mengonfirmasi akun.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'register page submits credentials and triggers login navigation',
    (tester) async {
      String? submittedEmail;
      String? submittedPassword;
      bool navigatedToLogin = false;

      await tester.pumpWidget(
        MaterialApp(
          home: RegisterPage(
            onSubmit: (email, password) async {
              submittedEmail = email;
              submittedPassword = password;
            },
            onNavigateToLogin: () => navigatedToLogin = true,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'new@example.test');
      await tester.enterText(find.byType(TextField).at(1), 'secret123');
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(submittedEmail, 'new@example.test');
      expect(submittedPassword, 'secret123');

      await tester.tap(find.text('Sudah punya akun? Masuk'));
      await tester.pump();
      expect(navigatedToLogin, isTrue);
    },
  );

  testWidgets(
    'register page submits credentials and triggers login navigation',
    (tester) async {
      String? submittedEmail;
      String? submittedPassword;
      bool navigatedToLogin = false;

      await tester.pumpWidget(
        MaterialApp(
          home: RegisterPage(
            onSubmit: (email, password) async {
              submittedEmail = email;
              submittedPassword = password;
            },
            onNavigateToLogin: () => navigatedToLogin = true,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'new@example.test');
      await tester.enterText(find.byType(TextField).at(1), 'secret123');
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(submittedEmail, 'new@example.test');
      expect(submittedPassword, 'secret123');

      await tester.tap(find.text('Sudah punya akun? Masuk'));
      await tester.pump();
      expect(navigatedToLogin, isTrue);
    },
  );
}
