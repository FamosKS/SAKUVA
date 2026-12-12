import 'dart:async';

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
    expect(find.byKey(const Key('login_error_banner')), findsOneWidget);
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
    'login page validates empty inputs locally, shows busy state, and avoids landscape overflow',
    (tester) async {
      int submitCalls = 0;
      final Completer<void> completer = Completer<void>();

      tester.view.physicalSize = const Size(820, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(
            onSubmit: (email, password) async {
              submitCalls += 1;
              await completer.future;
            },
            onNavigateToRegister: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Email'), findsWidgets);
      expect(find.bySemanticsLabel('Password'), findsWidgets);

      // Empty submit blocked by client-side validation
      await tester.ensureVisible(find.byKey(const Key('login_submit_button')));
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pump();
      expect(submitCalls, 0);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);

      // Valid submit triggers busy loading state and blocks duplicate taps
      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'student@example.invalid',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'secret123',
      );
      await tester.ensureVisible(find.byKey(const Key('login_submit_button')));
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pump();

      expect(submitCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Second tap while busy is ignored
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pump();
      expect(submitCalls, 1);

      completer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
