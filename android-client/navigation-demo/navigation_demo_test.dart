import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seapoint_demo/navigation_demo_controller.dart';
import 'package:seapoint_demo/navigation_demo_screen.dart';

void main() {
  test('demo is explicitly simulated and starts without any real movement', () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    expect(demo.isSimulation, isTrue);
    expect(demo.playing, isFalse);
    expect(demo.position, NavigationDemoController.route.first);
    expect(demo.distanceNm, 0);
    demo.tick(1);
    expect(demo.elapsedSeconds, 0);
  });
  test('bypassing early turns advances directly to the eastbound fourth leg',
      () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.skipTurns();
    expect(demo.activeLeg, 3);
    expect(demo.course, closeTo(90, 1));
    expect(demo.distanceNm, 0);
    expect(demo.segments.length, 2);
  });
  test(
      'simulated travel updates speeds, track and elapsed time in nautical units',
      () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.playPause();
    demo.tick(10);
    expect(demo.elapsedSeconds, 10);
    expect(demo.speedKnots, 15);
    expect(demo.maximumSpeedKnots, 15);
    expect(demo.averageSpeedKnots, closeTo(15, .01));
    expect(demo.distanceNm, closeTo(15 * 10 / 3600, .0001));
    expect(demo.segments.single.length, 2);
  });
  test(
      'a jump does not invent travelled distance or connect separate track segments',
      () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.playPause();
    demo.tick(10);
    final distance = demo.distanceNm;
    final end = demo.segments.first.last;
    demo.skipTurns();
    expect(demo.distanceNm, distance);
    expect(demo.segments.first.last, end);
    expect(demo.segments.last.single, demo.position);
  });
  test('a stale synthetic GPS fix hides guidance until a new fix arrives', () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.playPause();
    demo.tick(1);
    demo.simulateGpsGap();
    final point = demo.position;
    final distance = demo.distanceNm;
    demo.tick(11);
    expect(demo.hasFreshFix, isFalse);
    expect(demo.course, isNull);
    expect(demo.guidance, isEmpty);
    expect(demo.position, point);
    demo.tick(10);
    expect(demo.hasFreshFix, isTrue);
    expect(demo.segments.length, 2);
    expect(demo.distanceNm, distance);
  });
  test('pause freezes playback and reset clears only this simulation', () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.playPause();
    demo.tick(5);
    demo.playPause();
    demo.tick(5);
    expect(demo.elapsedSeconds, 5);
    demo.reset();
    expect(demo.elapsedSeconds, 0);
    expect(demo.distanceNm, 0);
    expect(demo.activeLeg, 0);
    expect(demo.playing, isFalse);
    expect(demo.finished, isFalse);
  });
  test('trip completion freezes the summary without spinning the needle north',
      () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.playPause();
    for (var i = 0; i < 5000 && !demo.finished; i++) {
      demo.tick(.1);
    }
    expect(demo.finished, isTrue);
    expect(demo.position, NavigationDemoController.route.last);
    expect(demo.heading, closeTo(90, 1));
    expect(demo.speedKnots, 0);
    final elapsed = demo.elapsedSeconds;
    final distance = demo.distanceNm;
    demo.tick(10);
    expect(demo.elapsedSeconds, elapsed);
    expect(demo.distanceNm, distance);
  });
  test('invalid simulation intervals cannot corrupt metrics', () {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    demo.playPause();
    for (final value in [double.nan, double.infinity, -1.0, 0.0, 61.0]) {
      demo.tick(value);
    }
    expect(demo.elapsedSeconds, 0);
    expect(demo.distanceNm, 0);
  });
  testWidgets(
      'demo controls advance the visible course card without a GPS device',
      (tester) async {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      DemoCourseCard(controller: demo),
      NavigationDemoControls(controller: demo, playback: 8, onPlayback: () {}),
    ]))));
    expect(find.text('Leg 1 of 4'), findsOneWidget);
    await tester.tap(find.text('Skip turns'));
    await tester.pump();
    expect(find.text('Leg 4 of 4'), findsOneWidget);
    expect(find.text('Course 090°'), findsOneWidget);
    await tester.tap(find.text('Play demo'));
    await tester.pump();
    expect(demo.playing, isTrue);
    expect(find.text('Pause'), findsOneWidget);
  });
  testWidgets('GPS outage is clearly labelled as simulated', (tester) async {
    final demo = NavigationDemoController();
    addTearDown(demo.dispose);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: DemoCourseCard(controller: demo))));
    demo.playPause();
    demo.simulateGpsGap();
    demo.tick(11);
    await tester.pump();
    expect(find.text('Waiting for simulated GPS'), findsOneWidget);
    expect(find.text('Simulated GPS gap'), findsOneWidget);
  });
}
