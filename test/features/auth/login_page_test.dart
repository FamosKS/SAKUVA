import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/login_page.dart';

void main() {
  testWidgets('login page renders safe auth error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          error: const AuthError(
            code: AuthErrorCode.invalidCredentials,
            message: 'Email atau password tidak valid.',
          ),
        ),
      ),
    );

    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Email atau password tidak valid.'), findsOneWidget);
  });

  testWidgets(
    'login page submits credentials and triggers register navigation',
    (tester) async {
      String? submittedEmail;
      String? submittedPassword;
      bool navigatedToRegister = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(
            onSubmit: (email, password) async {
              submittedEmail = email;
              submittedPassword = password;
            },
            onNavigateToRegister: () => navigatedToRegister = true,
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextField).at(0),
        ' user@example.test ',
      );
      await tester.enterText(find.byType(TextField).at(1), 'secret123');
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(submittedEmail, 'user@example.test');
      expect(submittedPassword, 'secret123');

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pump();
      expect(navigatedToRegister, isTrue);
    },
  );

  testWidgets(
    'login page submits credentials and triggers register navigation',
    (tester) async {
      String? submittedEmail;
      String? submittedPassword;
      bool navigatedToRegister = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(
            onSubmit: (email, password) async {
              submittedEmail = email;
              submittedPassword = password;
            },
            onNavigateToRegister: () => navigatedToRegister = true,
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextField).at(0),
        ' user@example.test ',
      );
      await tester.enterText(find.byType(TextField).at(1), 'secret123');
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(submittedEmail, 'user@example.test');
      expect(submittedPassword, 'secret123');

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pump();
      expect(navigatedToRegister, isTrue);
    },
  );
}
