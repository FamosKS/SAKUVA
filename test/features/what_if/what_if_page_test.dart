import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/what_if/what_if_page.dart';

SakuvaFinancialApi _buildApi({
  int availableBalance = 800000,
  String trackingStatus = 'COMPLETE',
  bool failApi = false,
}) {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'http://127.0.0.1:8000'),
    tokenProvider: () => 'test-token',
    httpClient: MockClient((request) async {
      if (failApi) {
        return http.Response('err', 500);
      }
      if (request.url.path == '/api/v1/periods') {
        return http.Response(
          jsonEncode(<String, Object?>{
            'success': true,
            'message': 'ok',
            'data': <Object?>[
              <String, Object?>{
                'id': 'p-1',
                'name': 'Desember 2026',
                'start_date': '2026-11-18',
                'end_date': '2026-12-17',
                'opening_balance': 200000,
                'status': 'ACTIVE',
              },
            ],
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{
            'period_id': 'p-1',
            'opening_balance': 200000,
            'total_income': 1500000,
            'total_expense': 900000,
            'available_balance': availableBalance,
            'budget_status': const <Object?>[],
            'tracking_status': trackingStatus,
          },
        }),
        200,
        headers: const <String, String>{'content-type': 'application/json'},
      );
    }),
  );
  return SakuvaFinancialApi(client);
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: SakuvaTheme.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'renders purchase simulation (Rp550.000, 31%), provenance banner & 44dp+ targets',
    (tester) async {
      await tester.pumpWidget(_wrap(WhatIfPage(api: _buildApi())));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('what_if_provenance_banner')),
        findsOneWidget,
      );
      expect(find.text('Rp550.000'), findsOneWidget);
      expect(find.text('31%'), findsOneWidget);

      final resetSize = tester.getSize(
        find.byKey(const Key('what_if_reset_button')),
      );
      expect(resetSize.height, greaterThanOrEqualTo(44));
    },
  );

  testWidgets(
    'C-01: displays unavailable percentage copy when actual available balance is negative',
    (tester) async {
      await tester.pumpWidget(
        _wrap(WhatIfPage(api: _buildApi(availableBalance: -100000))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum dapat dihitung'), findsOneWidget);
      expect(find.textContaining('tidak positif'), findsOneWidget);
      expect(find.byKey(const Key('what_if_deficit_banner')), findsOneWidget);
    },
  );

  testWidgets(
    'C-01: displays >100% percentage and explanation when purchase exceeds positive funds',
    (tester) async {
      await tester.pumpWidget(
        _wrap(WhatIfPage(api: _buildApi(availableBalance: 800000))),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('what_if_input_plannedPurchase')),
        '1000000',
      );
      await tester.pumpAndSettle();

      expect(find.text('125% (melebihi dana)'), findsOneWidget);
      expect(find.textContaining('setara 125%'), findsOneWidget);
    },
  );

  testWidgets(
    'C-02 & E-02: reduction mode toggles savings allocation vs cashflow headroom in UI',
    (tester) async {
      await tester.pumpWidget(_wrap(WhatIfPage(api: _buildApi())));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('what_if_mode_reduction')));
      await tester.pumpAndSettle();

      expect(find.text('Rp150.000/bulan'), findsOneWidget);
      expect(find.text('Estimasi 6 bulan'), findsOneWidget);
      expect(find.textContaining('Ruang Sisa Kas Bebas'), findsOneWidget);

      final toggle = find.byKey(const Key('what_if_allocate_reduction_toggle'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(find.text('Rp225.000/bulan'), findsOneWidget);
      expect(find.text('Estimasi 4 bulan'), findsOneWidget);
      expect(find.textContaining('Dialokasikan ke Tabungan'), findsOneWidget);
    },
  );

  testWidgets(
    'E-01 & C-04: disables use-actual toggle on UNKNOWN status and discloses provenance',
    (tester) async {
      await tester.pumpWidget(
        _wrap(WhatIfPage(api: _buildApi(trackingStatus: 'UNKNOWN'))),
      );
      await tester.pumpAndSettle();

      final sw = tester.widget<SwitchListTile>(
        find.byKey(const Key('what_if_use_actual_toggle')),
      );
      expect(sw.onChanged, isNull);
      expect(sw.value, isFalse);

      final tile = find.byKey(const Key('what_if_assumptions_tile'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Asumsi Pengguna (input manual)'),
        findsOneWidget,
      );
    },
  );

  testWidgets('shows validation error card on invalid Rupiah input', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(WhatIfPage(api: _buildApi())));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('what_if_input_plannedPurchase')),
      '12.5',
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('what_if_validation_error_card')),
      findsOneWidget,
    );
  });

  testWidgets(
    'UX-F01: renders at 360x820dp @ 1.0x and 1.3x without RenderFlex overflow and keeps unit chips within bounds',
    (tester) async {
      for (final double scale in <double>[1.0, 1.3]) {
        tester.view.physicalSize = const Size(720, 1640);
        tester.view.devicePixelRatio = 2.0;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          tester.view.reset();
        });

        await tester.pumpWidget(_wrap(WhatIfPage(api: _buildApi())));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final Rect bulananRect = tester.getRect(find.text('Bulanan'));
        final Rect mingguanRect = tester.getRect(find.text('Mingguan'));
        expect(bulananRect.right, lessThanOrEqualTo(360));
        expect(mingguanRect.right, lessThanOrEqualTo(360));
      }
    },
  );

  testWidgets(
    'Reset button clears typed per-category reduction inputs visually',
    (tester) async {
      final api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'http://127.0.0.1:8000'),
          tokenProvider: () => 'test-token',
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/v1/periods') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'success': true,
                  'message': 'ok',
                  'data': <Object?>[
                    <String, Object?>{
                      'id': 'p-1',
                      'name': 'Desember 2026',
                      'start_date': '2026-11-18',
                      'end_date': '2026-12-17',
                      'opening_balance': 200000,
                      'status': 'ACTIVE',
                    },
                  ],
                }),
                200,
                headers: const <String, String>{
                  'content-type': 'application/json',
                },
              );
            }
            if (request.url.path == '/api/v1/dashboard/categories') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'success': true,
                  'message': 'ok',
                  'data': <Object?>[
                    <String, Object?>{
                      'category_id': 'cat-food',
                      'category_name': 'Makanan & Minuman',
                      'total_amount': 200000,
                    },
                  ],
                }),
                200,
                headers: const <String, String>{
                  'content-type': 'application/json',
                },
              );
            }
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'message': 'ok',
                'data': <String, Object?>{
                  'period_id': 'p-1',
                  'opening_balance': 200000,
                  'total_income': 1500000,
                  'total_expense': 900000,
                  'available_balance': 800000,
                  'budget_status': const <Object?>[],
                  'tracking_status': 'COMPLETE',
                },
              }),
              200,
              headers: const <String, String>{
                'content-type': 'application/json',
              },
            );
          }),
        ),
      );

      await tester.pumpWidget(_wrap(WhatIfPage(api: api)));
      await tester.pumpAndSettle();

      final mainScrollable = find.byType(Scrollable).first;
      final catFieldFinder = find.byKey(const Key('what_if_cat_cut_cat-food'));
      await tester.scrollUntilVisible(
        catFieldFinder,
        300,
        scrollable: mainScrollable,
      );
      await tester.pumpAndSettle();
      await tester.enterText(catFieldFinder, '50000');
      await tester.pumpAndSettle();
      expect(find.text('50000'), findsOneWidget);

      final resetButton = find.byKey(const Key('what_if_reset_button'));
      await tester.scrollUntilVisible(
        resetButton,
        -300,
        scrollable: mainScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(resetButton);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        catFieldFinder,
        300,
        scrollable: mainScrollable,
      );
      await tester.pumpAndSettle();
      final editable = tester.widget<TextField>(
        find.descendant(of: catFieldFinder, matching: find.byType(TextField)),
      );
      expect(editable.controller?.text, '0');
      expect(find.text('50000'), findsNothing);
    },
  );
}
