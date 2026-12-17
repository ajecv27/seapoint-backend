import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seapoint_demo/official_weather_links.dart';

void main() {
  const antigua = 'High Surf Warning for Antigua';
  const barbuda = 'High Surf Warning for Barbuda';
  const urls = {
    antigua: 'https://www.antiguamet.com/antigua-warning.pdf',
    barbuda: 'https://www.antiguamet.com/barbuda-warning.pdf',
  };

  Future<void> open(
    WidgetTester tester,
    List<String> alerts,
    void Function(String?) selected,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => selected(
                await selectOfficialWeatherLink(
                  context,
                  alerts: alerts,
                  alertUrl: (alert) => urls[alert]!,
                ),
              ),
              child: const Text('Open official weather'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open official weather'));
    await tester.pumpAndSettle();
  }

  testWidgets('two island warnings offer three links including the bulletin', (
    tester,
  ) async {
    for (final title in ['Met Office bulletin', antigua, barbuda]) {
      String? selected;
      await open(tester, [antigua, barbuda], (value) => selected = value);
      expect(find.byType(ListTile), findsNWidgets(3));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(
        selected,
        title == 'Met Office bulletin' ? metOfficeBulletinUrl : urls[title],
      );
    }
  });

  testWidgets('one warning still offers the daily bulletin', (tester) async {
    String? selected;
    await open(tester, [antigua], (value) => selected = value);
    expect(find.byType(ListTile), findsNWidgets(2));
    await tester.tap(find.text('Met Office bulletin'));
    await tester.pumpAndSettle();
    expect(selected, metOfficeBulletinUrl);
  });

  testWidgets('no warnings opens the bulletin directly', (tester) async {
    String? selected;
    await open(tester, [], (value) => selected = value);
    expect(find.byType(AlertDialog), findsNothing);
    expect(selected, metOfficeBulletinUrl);
  });

  testWidgets('dismissing the menu opens no link', (tester) async {
    String? selected = 'not dismissed';
    await open(tester, [antigua, barbuda], (value) => selected = value);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(selected, isNull);
  });
}
