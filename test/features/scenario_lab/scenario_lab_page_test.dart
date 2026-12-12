import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_catalog.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_controller.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_page.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_presenter.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: SakuvaTheme.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'complete 6-stage SL-01 flow at 360dp verifies Q1 exact label, F-SL-M02 sticky bar & 44dp+, F-SL-H01 neutral Step 3, and F-SL-L02 zero reflection TextFields',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_wrap(const ScenarioLabPage()));
      await tester.pumpAndSettle();

      // Step 1: Intro + Provenance banner
      expect(
        find.byKey(const Key('scenario_lab_provenance_banner')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Tidak Mengubah Saldo Aktual'),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('scenario_lab_start_button')),
      );
      await tester.tap(find.byKey(const Key('scenario_lab_start_button')));
      await tester.pumpAndSettle();

      // Step 2: Sticky balance bar + exact Q1 label + 44dp+ targets
      expect(
        find.byKey(const Key('scenario_lab_sticky_balance_bar')),
        findsOneWidget,
      );
      final helperBtn = find.byKey(
        const Key('scenario_lab_neutral_example_button'),
      );
      expect(helperBtn, findsOneWidget);
      expect(
        find.text(ScenarioLabPresenter.neutralExampleButtonLabel),
        findsOneWidget,
      );
      expect(find.text('Isi Contoh Netral — Bukan Patokan'), findsOneWidget);
      expect(tester.getSize(helperBtn).height, greaterThanOrEqualTo(44));

      final plusChip = find.byKey(const Key('scenario_lab_init_plus_makan'));
      await tester.ensureVisible(plusChip);
      expect(tester.getSize(plusChip).height, greaterThanOrEqualTo(44));

      await tester.ensureVisible(helperBtn);
      await tester.tap(helperBtn);
      await tester.pumpAndSettle();

      final toEvent = find.byKey(const Key('scenario_lab_to_event_button'));
      await tester.ensureVisible(toEvent);
      await tester.tap(toEvent);
      await tester.pumpAndSettle();

      // Step 3 (F-SL-H01): Neutral adjustment phrasing, NEVER premature "Defisit"
      expect(
        find.byKey(const Key('scenario_lab_step3_impact_card')),
        findsOneWidget,
      );
      expect(find.textContaining('Perlu Penyesuaian'), findsOneWidget);
      expect(find.textContaining('Defisit'), findsNothing);

      final toAdj = find.byKey(const Key('scenario_lab_to_adjustment_button'));
      await tester.ensureVisible(toAdj);
      await tester.tap(toAdj);
      await tester.pumpAndSettle();

      // Step 4: Sticky bar stays visible; adjust tabungan_cadangan down to cover E
      expect(
        find.byKey(const Key('scenario_lab_sticky_balance_bar')),
        findsOneWidget,
      );
      final minusTab = find.byKey(
        const Key('scenario_lab_final_minus_tabungan_cadangan'),
      );
      await tester.ensureVisible(minusTab);
      expect(tester.getSize(minusTab).height, greaterThanOrEqualTo(44));
      await tester.tap(minusTab);
      await tester.tap(minusTab);
      await tester.tap(minusTab);
      await tester.pumpAndSettle();

      final toCompare = find.byKey(
        const Key('scenario_lab_to_comparison_button'),
      );
      await tester.ensureVisible(toCompare);
      await tester.tap(toCompare);
      await tester.pumpAndSettle();

      // Step 5: Comparison card & stacked category rows
      expect(
        find.byKey(const Key('scenario_lab_summary_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('scenario_lab_compare_tabungan_cadangan')),
        findsOneWidget,
      );
      expect(find.text('-Rp75.000'), findsOneWidget);

      final toReflect = find.byKey(
        const Key('scenario_lab_to_reflection_button'),
      );
      await tester.ensureVisible(toReflect);
      await tester.tap(toReflect);
      await tester.pumpAndSettle();

      // Step 6 (F-SL-L02 & FR-19 REMOVED): Read-only prompts, zero TextFields
      expect(
        find.byKey(const Key('scenario_lab_reflection_prompt_0')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SL-02 separates mandatory E (Rp110.000) from optional O (Rp180.000) and displays transparent shortfall when D > 0',
    (tester) async {
      final ctrl = ScenarioLabController(
        initialScenario: ScenarioLabCatalog.sl02,
      );
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(_wrap(ScenarioLabPage(controller: ctrl)));
      await tester.pumpAndSettle();

      ctrl.startAllocation();
      ctrl.applyNeutralExample();
      ctrl.proceedFromAllocation();
      await tester.pumpAndSettle();

      // Step 3: Two distinct cards for E and O
      expect(
        find.byKey(const Key('scenario_lab_mandatory_event_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('scenario_lab_optional_event_card')),
        findsOneWidget,
      );

      ctrl.proceedToAdjustment();
      await tester.pumpAndSettle();

      final acceptChip = find.byKey(const Key('scenario_lab_optional_accept'));
      await tester.ensureVisible(acceptChip);
      await tester.tap(acceptChip);
      await tester.pumpAndSettle();

      ctrl.proceedToComparison();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('scenario_lab_shortfall_banner')),
        findsOneWidget,
      );
      expect(
        find.textContaining('kekurangan dana simulasi sebesar Rp240.000'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('scenario_lab_optional_summary_text')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'F-SL-H02: SL-03 displays neutral non-grading wording when savings adjusted below Rp120.000',
    (tester) async {
      final ctrl = ScenarioLabController(
        initialScenario: ScenarioLabCatalog.sl03,
      );
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(_wrap(ScenarioLabPage(controller: ctrl)));
      ctrl.startAllocation();
      ctrl.applyNeutralExample();
      ctrl.proceedFromAllocation();
      ctrl.proceedToAdjustment();
      ctrl.updateFinalField('alokasi_tabungan', '50000');
      ctrl.proceedToComparison();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('scenario_lab_savings_intent_text')),
        findsOneWidget,
      );
      expect(find.textContaining('disesuaikan sementara'), findsOneWidget);
      expect(find.textContaining('Gagal'), findsNothing);
      expect(find.textContaining('Lulus'), findsNothing);
    },
  );
}
