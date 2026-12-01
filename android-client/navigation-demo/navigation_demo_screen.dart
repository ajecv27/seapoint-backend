import 'dart:async';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'navigation_boat_marker.dart';
import 'navigation_demo_controller.dart';

/// A separate simulator. It never starts GPS or the real trip recorder.
class NavigationDemoScreen extends StatefulWidget {
  const NavigationDemoScreen({super.key});
  @override
  State<NavigationDemoScreen> createState() => _NavigationDemoScreenState();
}

class _NavigationDemoScreenState extends State<NavigationDemoScreen> {
  final _demo = NavigationDemoController();
  MapLibreMapController? _map;
  Timer? _timer;
  bool _styleReady = false;
  bool _updatingMap = false;
  bool _mapPending = false;
  bool _projecting = false;
  bool _projectPending = false;
  bool _summaryShown = false;
  Offset? _boat;
  double _bearing = 0;
  double _playback = 8;
  String? _mapNotice;

  @override
  void initState() {
    super.initState();
    _demo.addListener(_changed);
    _timer = Timer.periodic(
        const Duration(milliseconds: 100), (_) => _demo.tick(.1 * _playback));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _demo.removeListener(_changed);
    _demo.dispose();
    _map?.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    unawaited(_updateMap());
    unawaited(_project());
    if (!_demo.finished) _summaryShown = false;
    if (_demo.finished && !_summaryShown) {
      _summaryShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                    title: const Text('Demo summary'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Simulated trip — no real trip was saved.'),
                      const SizedBox(height: 16),
                      Text(
                          'Average speed: ${_demo.averageSpeedKnots.toStringAsFixed(1)} kt'),
                      Text(
                          'Maximum speed: ${_demo.maximumSpeedKnots.toStringAsFixed(1)} kt'),
                      Text(
                          'Distance: ${_demo.distanceNm.toStringAsFixed(2)} NM'),
                      Text('Elapsed: ${demoElapsed(_demo.elapsedSeconds)}'),
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Done'))
                    ],
                  )));
        }
      });
    }
  }

  Map<String, dynamic> _feature(String type, Object coordinates) => {
        'type': 'FeatureCollection',
        'features': [
          {
            'type': 'Feature',
            'properties': {'simulated': true},
            'geometry': {'type': type, 'coordinates': coordinates},
          }
        ],
      };
  Map<String, dynamic> get _empty =>
      {'type': 'FeatureCollection', 'features': []};
  List<List<double>> _coordinates(Iterable<LatLng> points) =>
      points.map((p) => [p.longitude, p.latitude]).toList();
  Map<String, dynamic> _line(List<LatLng> points) =>
      points.length < 2 ? _empty : _feature('LineString', _coordinates(points));

  Future<void> _styleLoaded() async {
    final map = _map;
    if (map == null) return;
    try {
      for (final id in ['demo-plan', 'demo-track', 'demo-guidance']) {
        await map.addGeoJsonSource(id, _empty);
      }
      await map.addLineLayer(
          'demo-plan',
          'demo-plan-line',
          const LineLayerProperties(
              lineColor: '#25B8FF',
              lineWidth: 3.5,
              lineDasharray: [
                'literal',
                [2.4, 1.6]
              ],
              lineCap: 'round',
              lineJoin: 'round'));
      await map.addLineLayer(
          'demo-track',
          'demo-track-white',
          const LineLayerProperties(
              lineColor: '#FFFFFF',
              lineWidth: 4,
              lineCap: 'round',
              lineJoin: 'round'));
      await map.addLineLayer(
          'demo-track',
          'demo-track-black',
          const LineLayerProperties(
              lineColor: '#000000',
              lineWidth: 2.25,
              lineCap: 'round',
              lineJoin: 'round'));
      await map.addLineLayer(
          'demo-guidance',
          'demo-guidance-line',
          const LineLayerProperties(
              lineColor: '#75E7FF',
              lineWidth: 2.5,
              lineCap: 'round',
              lineJoin: 'round'));
      if (!mounted) return;
      _styleReady = true;
      await _updateMap();
      await _project();
    } catch (_) {
      if (mounted) {
        setState(() =>
            _mapNotice = 'Sample map unavailable. Demo controls still work.');
      }
    }
  }

  Future<void> _updateMap() async {
    _mapPending = true;
    if (_updatingMap || !_styleReady || _map == null) return;
    _updatingMap = true;
    try {
      while (_mapPending && mounted && _styleReady) {
        _mapPending = false;
        final lines = _demo.segments
            .where((s) => s.length >= 2)
            .map(_coordinates)
            .toList();
        await _map!.setGeoJsonSource(
            'demo-plan', _line(NavigationDemoController.route));
        await _map!.setGeoJsonSource('demo-track',
            lines.isEmpty ? _empty : _feature('MultiLineString', lines));
        await _map!.setGeoJsonSource('demo-guidance', _line(_demo.guidance));
      }
    } catch (_) {/* Recreate overlays on the next style load. */} finally {
      _updatingMap = false;
    }
  }

  Future<void> _project() async {
    _projectPending = true;
    if (_projecting || !_styleReady || _map == null) return;
    _projecting = true;
    try {
      while (_projectPending && mounted) {
        _projectPending = false;
        final point = await _map!.toScreenLocation(_demo.position);
        if (!mounted) return;
        final logical = logicalBoatPosition(point.x.toDouble(),
            point.y.toDouble(), MediaQuery.devicePixelRatioOf(context),
            android: usesAndroidMapPixels);
        if (!_projectPending) setState(() => _boat = logical);
      }
    } catch (_) {
      if (mounted) setState(() => _boat = null);
    } finally {
      _projecting = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF08243A),
        appBar: AppBar(title: const Text('Navigation demo')),
        body: Column(children: [
          const Material(
              color: Color(0xFFFFE8A3),
              child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 9, horizontal: 16),
                  child: Text(
                      'DEMO • Simulated positions • No real trip is saved',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Color(0xFF392900),
                          fontWeight: FontWeight.bold)))),
          Expanded(
              child: Stack(children: [
            Positioned.fill(
                child: MapLibreMap(
              styleString: 'https://tiles.openfreemap.org/styles/liberty',
              initialCameraPosition: const CameraPosition(
                  target: LatLng(17.186, -61.868), zoom: 11.8),
              compassEnabled: false,
              trackCameraPosition: true,
              onMapCreated: (map) => _map = map,
              onStyleLoadedCallback: _styleLoaded,
              onCameraMove: (camera) {
                _bearing = camera.bearing;
                unawaited(_project());
              },
            )),
            if (_boat != null)
              Positioned(
                  left: _boat!.dx - NavigationBoatMarker.size / 2,
                  top: _boat!.dy - NavigationBoatMarker.size / 2,
                  child: NavigationBoatMarker(
                      heading: _demo.heading, mapBearing: _bearing)),
            Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: DemoCourseCard(controller: _demo)),
            if (_mapNotice != null)
              Positioned(
                  top: 105,
                  left: 12,
                  right: 12,
                  child: Material(
                      color: Colors.amber.shade100,
                      child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(_mapNotice!)))),
          ])),
          NavigationDemoControls(
              controller: _demo,
              playback: _playback,
              onPlayback: () => setState(() => _playback = _playback == 4
                  ? 8
                  : _playback == 8
                      ? 12
                      : 4)),
        ]),
      );
}

String demoElapsed(double seconds) {
  final total = seconds.floor();
  return '${(total ~/ 3600).toString().padLeft(2, '0')}:'
      '${(total ~/ 60 % 60).toString().padLeft(2, '0')}:'
      '${(total % 60).toString().padLeft(2, '0')}';
}

class DemoCourseCard extends StatelessWidget {
  const DemoCourseCard({super.key, required this.controller});
  final NavigationDemoController controller;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final course = controller.course;
        return Material(
            color: const Color(0xDD08243A),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          controller.finished
                              ? 'Demo ended'
                              : course == null
                                  ? 'Waiting for simulated GPS'
                                  : 'Course ${course.round().toString().padLeft(3, '0')}°',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      Text(
                          'Leg ${controller.activeLeg + 1} of ${NavigationDemoController.route.length - 1}',
                          style: const TextStyle(color: Colors.white70)),
                      if (controller.gpsGap)
                        const Text('Simulated GPS gap',
                            style: TextStyle(color: Colors.amber)),
                    ])));
      });
}

class NavigationDemoControls extends StatelessWidget {
  const NavigationDemoControls(
      {super.key,
      required this.controller,
      required this.playback,
      required this.onPlayback});
  final NavigationDemoController controller;
  final double playback;
  final VoidCallback onPlayback;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) => SafeArea(
          top: false,
          child: Material(
              color: const Color(0xFF08243A),
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton.icon(
                              onPressed: controller.finished
                                  ? null
                                  : controller.playPause,
                              icon: Icon(controller.playing
                                  ? Icons.pause
                                  : Icons.play_arrow),
                              label: Text(
                                  controller.playing ? 'Pause' : 'Play demo')),
                          TextButton(
                              onPressed: onPlayback,
                              child: Text('${playback.toInt()}× playback')),
                          IconButton(
                              tooltip: 'Restart demo',
                              onPressed: controller.reset,
                              icon: const Icon(Icons.replay,
                                  color: Colors.white)),
                        ]),
                    Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton(
                              onPressed: controller.finished
                                  ? null
                                  : controller.skipTurns,
                              child: const Text('Skip turns')),
                          TextButton(
                              onPressed: controller.finished
                                  ? null
                                  : controller.simulateGpsGap,
                              child: const Text('GPS gap')),
                          TextButton(
                              onPressed:
                                  controller.finished ? null : controller.stop,
                              child: const Text('End demo')),
                        ]),
                    Text(
                        'Speed ${controller.speedKnots.toStringAsFixed(1)} kt  •  Max ${controller.maximumSpeedKnots.toStringAsFixed(1)} kt',
                        style: const TextStyle(color: Colors.white)),
                    Text(
                        'Average ${controller.averageSpeedKnots.toStringAsFixed(1)} kt  •  ${controller.distanceNm.toStringAsFixed(2)} NM',
                        style: const TextStyle(color: Colors.white)),
                    Text(
                        'Elapsed ${demoElapsed(controller.elapsedSeconds)}  •  Heading ${controller.heading.round()}° (demo)',
                        style: const TextStyle(color: Colors.white70)),
                  ])))));
}
