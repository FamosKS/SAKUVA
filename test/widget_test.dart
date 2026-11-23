import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/main.dart';

void main() {
  testWidgets('SAKUVA app root is a Material app', (tester) async {
    await tester.pumpWidget(const SakuvaApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
