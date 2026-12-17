import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/login_page.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/transactions/quick_add_page.dart';
import 'package:sakuva/features/transactions/widgets/sakuva_quick_date_selector.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222222';
const String _kExpenseCategory1 = '33333333-3333-4333-8333-333333333331';
const String _kExpenseCategory2 = '33333333-3333-4333-8333-333333333332';
const String _kIncomeCategory1 = '33333333-3333-4333-8333-333333333333';

class _ControlledAuthService implements AuthService {
  _ControlledAuthService(this._controller, {this.failSignOut = false});

  final StreamController<SdkAuthEvent> _controller;
  bool failSignOut;
  int signOutCalls = 0;
  Completer<void>? pendingSignOut;

  @override
  Stream<SdkAuthEvent> get events => _controller.stream;

  @override
  bool get hasValidSession => true;

  @override
  String? get validAccessToken => 'test-token';

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    if (pendingSignOut != null) {
      await pendingSignOut!.future;
    }
    if (failSignOut) {
      throw StateError('network failed');
    }
    _controller.add(const SdkAuthEvent.signedOut());
  }
}

http.Response _json(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

SakuvaFinancialApi _buildMockApi({
  void Function(String path, Map<String, dynamic> body)? onPost,
}) {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
    tokenProvider: () => 'test-token',
    httpClient: MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/v1/periods') {
        return _json(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': _kPeriodId,
              'name': 'Desember 2026',
              'start_date': '2026-11-18',
              'end_date': '2026-12-17',
              'opening_balance': 200000,
              'status': 'ACTIVE',
            },
          ],
        });
      }
      if (request.method == 'GET' && request.url.path == '/api/v1/categories') {
        return _json(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': _kExpenseCategory1,
              'name': 'Makan & Minum',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
            <String, dynamic>{
              'id': _kExpenseCategory2,
              'name': 'Transportasi',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
            <String, dynamic>{
              'id': _kIncomeCategory1,
              'name': 'Uang Saku',
              'transaction_type': 'INCOME',
              'is_active': true,
            },
          ],
        });
      }
      if (request.method == 'GET' &&
          (request.url.path == '/api/v1/transaction-templates' ||
              request.url.path ==
                  '/api/v1/transaction-templates/suggestions')) {
        return _json(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': const <Object>[],
        });
      }
      if (request.method == 'POST' && request.url.path == '/api/v1/expenses') {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        onPost?.call(request.url.path, payload);
        return _json(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': <String, dynamic>{
            'transaction_id': '55555555-5555-4555-8555-555555555551',
            'amount': payload['amount'],
            'category': <String, dynamic>{
              'id': _kExpenseCategory1,
              'name': 'Makan & Minum',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
            'transaction_date': payload['transaction_date'],
            'entry_mode': 'QUICK_ADD',
            'created_at': '2026-12-17T05:00:00Z',
          },
        }, statusCode: 201);
      }
      if (request.method == 'POST' && request.url.path == '/api/v1/incomes') {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        onPost?.call(request.url.path, payload);
        return _json(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': <String, dynamic>{
            'id': '66666666-6666-4666-8666-666666666661',
            'period_id': _kPeriodId,
            'category_id': _kIncomeCategory1,
            'amount': payload['amount'],
            'transaction_date': payload['transaction_date'],
            'note': payload['note'],
            'created_at': '2026-12-17T05:00:00Z',
          },
        }, statusCode: 201);
      }
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': const <Object>[],
      });
    }),
  );
  return SakuvaFinancialApi(client);
}

void main() {
  group('TASK 04 Android — Logout confirmation dialog', () {
    testWidgets(
      'Batal keeps session active; Ya, Keluar enforces single-flight and surfaces errors without false logout',
      (tester) async {
        final stream = StreamController<SdkAuthEvent>.broadcast();
        final authService = _ControlledAuthService(stream, failSignOut: true);
        final controller = SessionController(authService);
        addTearDown(() async {
          controller.dispose();
          await stream.close();
        });

        await tester.pumpWidget(SakuvaApp(sessionController: controller));
        stream.add(const SdkAuthEvent.initialSession(hasSession: true));
        await tester.pumpAndSettle();

        // Tap Keluar opens dialog
        await tester.tap(find.byKey(const Key('app_shell_logout_button')));
        await tester.pumpAndSettle();
        expect(find.text('Keluar dari akun?'), findsOneWidget);
        expect(
          find.textContaining(
            'Apakah kamu yakin ingin keluar dari akun SAKUVA?',
          ),
          findsOneWidget,
        );

        // Tap Batal closes dialog without calling signOut
        await tester.tap(find.byKey(const Key('logout_dialog_cancel')));
        await tester.pumpAndSettle();
        expect(find.text('Keluar dari akun?'), findsNothing);
        expect(authService.signOutCalls, 0);
        expect(find.byType(LoginPage), findsNothing);

        // Re-open and verify duplicate tap guard + error handling
        final completer = Completer<void>();
        authService.pendingSignOut = completer;

        await tester.tap(find.byKey(const Key('app_shell_logout_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('logout_dialog_confirm')));
        await tester.pump();
        // Second tap while submitting is ignored
        await tester.tap(
          find.byKey(const Key('logout_dialog_confirm')),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(authService.signOutCalls, 1);

        // Complete with failure -> dialog stays open with error message
        completer.complete();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('logout_dialog_error')), findsOneWidget);
        expect(find.byType(LoginPage), findsNothing);

        // Retry with success -> signs out and navigates to LoginPage
        authService.pendingSignOut = null;
        authService.failSignOut = false;
        await tester.tap(find.byKey(const Key('logout_dialog_confirm')));
        await tester.pumpAndSettle();
        expect(authService.signOutCalls, 2);
        expect(find.byType(LoginPage), findsOneWidget);
      },
    );
  });

  group('TASK 05 Android — Quick Date Selection', () {
    test('resolveQuickTransactionDate uses pure calendar arithmetic without TZ drift', () {
      const todayIso = '2026-12-17';
      expect(
        resolveQuickTransactionDate(QuickTransactionDatePreset.today, todayIso),
        '2026-12-17',
      );
      expect(
        resolveQuickTransactionDate(
          QuickTransactionDatePreset.yesterday,
          todayIso,
        ),
        '2026-12-16',
      );
      expect(
        resolveQuickTransactionDate(
          QuickTransactionDatePreset.twoDaysAgo,
          todayIso,
        ),
        '2026-12-15',
      );
      expect(
        resolveQuickTransactionDate(
          QuickTransactionDatePreset.sevenDaysAgo,
          todayIso,
        ),
        '2026-12-10',
      );

      // Month boundary check
      expect(
        resolveQuickTransactionDate(
          QuickTransactionDatePreset.yesterday,
          '2026-12-01',
        ),
        '2026-11-30',
      );

      // Future date detection
      expect(isFutureTransactionDate('2026-12-18', todayIso), isTrue);
      expect(isFutureTransactionDate('2026-12-17', todayIso), isFalse);
      expect(isFutureTransactionDate('2026-12-10', todayIso), isFalse);
    });

    testWidgets(
      'QuickAddPage date presets update date field and reject future dates',
      (tester) async {
        Map<String, dynamic>? capturedPayload;
        final api = _buildMockApi(onPost: (_, body) => capturedPayload = body);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: QuickAddPage(
                api: api,
                now: () => DateTime.utc(2026, 12, 17, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        TextField dateField() =>
            tester.widget<TextField>(find.byKey(const Key('quick_add_date')));
        expect(dateField().controller?.text, '2026-12-17');

        // Tap Kemarin
        await tester.ensureVisible(
          find.byKey(const Key('quick_add_date_preset_yesterday')),
        );
        await tester.tap(
          find.byKey(const Key('quick_add_date_preset_yesterday')),
        );
        await tester.pumpAndSettle();
        expect(dateField().controller?.text, '2026-12-16');

        // Tap 2 hari lalu
        await tester.tap(find.byKey(const Key('quick_add_date_preset_2days')));
        await tester.pumpAndSettle();
        expect(dateField().controller?.text, '2026-12-15');

        // Tap 7 hari lalu
        await tester.tap(find.byKey(const Key('quick_add_date_preset_7days')));
        await tester.pumpAndSettle();
        expect(dateField().controller?.text, '2026-12-10');

        // Enter manual future date -> validation blocks submission
        await tester.enterText(
          find.byKey(const Key('quick_add_amount')),
          '20000',
        );
        await tester.enterText(
          find.byKey(const Key('quick_add_date')),
          '2026-12-20',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Tanggal transaksi tidak boleh melebihi hari ini.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();
        expect(capturedPayload, isNull);

        // Tap 2 hari lalu and submit -> stored date matches displayed date
        await tester.ensureVisible(
          find.byKey(const Key('quick_add_date_preset_2days')),
        );
        await tester.tap(find.byKey(const Key('quick_add_date_preset_2days')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();
        expect(capturedPayload, isNotNull);
        expect(capturedPayload!['transaction_date'], '2026-12-15');
        expect(capturedPayload!['amount'], 20000);
      },
    );
  });

  group('TASK 06 Android — Quick Amount Presets', () {
    testWidgets(
      'Amount presets replace nominal without adding, preserve amount across category changes, and work for both Expense and Income',
      (tester) async {
        final captured = <({String path, Map<String, dynamic> body})>[];
        final api = _buildMockApi(
          onPost: (path, body) => captured.add((path: path, body: body)),
        );

        tester.view.physicalSize = const Size(360, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 820),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                body: QuickAddPage(
                  api: api,
                  now: () => DateTime.utc(2026, 12, 17, 10, 0),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        TextField amountField() =>
            tester.widget<TextField>(find.byKey(const Key('quick_add_amount')));

        // Tap Rp10.000 then Rp50.000 -> replaces (50000, NOT 60000)
        await tester.ensureVisible(
          find.byKey(const Key('quick_add_amount_preset_10000')),
        );
        await tester.tap(
          find.byKey(const Key('quick_add_amount_preset_10000')),
        );
        await tester.pumpAndSettle();
        expect(amountField().controller?.text, '10000');

        await tester.tap(
          find.byKey(const Key('quick_add_amount_preset_50000')),
        );
        await tester.pumpAndSettle();
        expect(amountField().controller?.text, '50000');

        // Switching expense category MUST NOT overwrite amount
        await tester.ensureVisible(
          find.byKey(const Key('quick_add_cat_$_kExpenseCategory2')),
        );
        await tester.tap(
          find.byKey(const Key('quick_add_cat_$_kExpenseCategory2')),
        );
        await tester.pumpAndSettle();
        expect(amountField().controller?.text, '50000');

        // Manual editing remains fully functional
        await tester.enterText(
          find.byKey(const Key('quick_add_amount')),
          '37500',
        );
        await tester.pumpAndSettle();
        expect(amountField().controller?.text, '37500');

        // Switch to Pemasukan mode -> presets still work and submit integer Rupiah
        await tester.ensureVisible(find.text('Pemasukan'));
        await tester.tap(find.text('Pemasukan'));
        await tester.pumpAndSettle();
        expect(amountField().controller?.text, '37500');

        await tester.ensureVisible(
          find.byKey(const Key('quick_add_amount_preset_200000')),
        );
        await tester.tap(
          find.byKey(const Key('quick_add_amount_preset_200000')),
        );
        await tester.pumpAndSettle();
        expect(amountField().controller?.text, '200000');

        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();

        expect(captured.length, 1);
        expect(captured.first.path, '/api/v1/incomes');
        expect(captured.first.body['amount'], 200000);
        expect(captured.first.body['transaction_date'], '2026-12-17');

        // Verify no overflow errors occurred at 360x820 @ 1.3x text scale
        expect(tester.takeException(), isNull);
      },
    );
  });
}
