import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seapoint_demo/official_alert_summary.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    required String status,
    bool active = false,
    String marine = '',
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: OfficialAlertSummary(
          warningStatus: status,
          hasActiveWarnings: active,
          marineNotice: marine,
        ),
      ),
    ),
  );

  const advisory = 'Small Craft and High Surf Advisories are in Effect.';

  testWidgets(
    'the bulletin advisory remains visible when other checks cannot confirm alerts',
    (tester) async {
      for (final status in [
        'Unable to confirm alerts',
        'Alerts not updated',
        'Check official alerts',
        'Checking alerts…',
        'Alerts unavailable',
      ]) {
        await show(tester, status: status, marine: advisory);
        expect(find.text('Marine: $advisory'), findsOneWidget);
        expect(find.textContaining(status, findRichText: true), findsNothing);
        expect(
          find.textContaining('Alerts:', findRichText: true),
          findsNothing,
        );
      }
    },
  );

  testWidgets('no warning produces no placeholder or all-clear row', (
    tester,
  ) async {
    for (final status in ['Unable to confirm alerts', 'No active alerts']) {
      await show(tester, status: status);
      expect(find.byType(Text), findsNothing);
    }
  });

  testWidgets('other actual warnings remain visible alongside the bulletin', (
    tester,
  ) async {
    await show(
      tester,
      status: 'Hurricane Warning · Further updates unavailable',
      active: true,
      marine: advisory,
    );
    expect(
      find.text('Alerts: Hurricane Warning', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Marine: $advisory'), findsOneWidget);
    expect(
      find.textContaining('Further updates unavailable', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('a replacement bulletin removes the previous advisory', (
    tester,
  ) async {
    await show(tester, status: 'Unable to confirm alerts', marine: advisory);
    await show(tester, status: 'Unable to confirm alerts');
    expect(find.textContaining(advisory), findsNothing);
    expect(find.byType(Text), findsNothing);
  });
}
