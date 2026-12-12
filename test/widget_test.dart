import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/main.dart';

void main() {
  testWidgets('SAKUVA app root is a Material app', (tester) async {
    await tester.pumpWidget(const SakuvaApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('SakuvaBootstrapErrorApp displays non-secret diagnostic code', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SakuvaBootstrapErrorApp(diagnosticCode: 'SUPABASE_DEFINE_MISSING'),
    );

    expect(
      find.text('Konfigurasi aplikasi tidak tersedia atau tidak valid.'),
      findsOneWidget,
    );
    expect(
      find.text('Kode diagnostik: SUPABASE_DEFINE_MISSING'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
