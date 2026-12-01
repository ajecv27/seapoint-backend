import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'live_guidance.dart';

/// Synthetic offshore positions only. This controller has no GPS, trip-storage,
/// preferences or weather dependencies and cannot create a recorded real trip.
class NavigationDemoController extends ChangeNotifier {
  static const route = <LatLng>[
    LatLng(17.200, -61.900),
    LatLng(17.205, -61.900),
    LatLng(17.205, -61.895),
    LatLng(17.205, -61.890),
    LatLng(17.205, -61.885),
  ];
  static const simulatedSpeedKnots = 15.0;
  LatLng position = route.first;
  LatLng _vessel = route.first;
  final List<List<LatLng>> _segments = [
    [route.first]
  ];
  int activeLeg = 0;
  int _cursor = 0;
  double elapsedSeconds = 0;
  double _lastFixAt = 0;
  double _gapUntil = 0;
  double _metres = 0;
  double maximumSpeedKnots = 0;
  bool playing = false;
  bool finished = false;
  bool _newSegment = false;

  bool get isSimulation => true;
  bool get gpsGap => elapsedSeconds < _gapUntil;
  bool get hasFreshFix => elapsedSeconds - _lastFixAt <= 10;
  double? get course => hasFreshFix && !finished
      ? guidanceBearing(position, route[activeLeg + 1])
      : null;
  double get heading => _cursor >= route.length - 1
      ? guidanceBearing(route[route.length - 2], route.last)
      : guidanceBearing(_vessel, route[_cursor + 1]);
  double get speedKnots =>
      playing && !gpsGap && !finished ? simulatedSpeedKnots : 0;
  double get distanceNm => _metres / 1852;
  double get averageSpeedKnots =>
      elapsedSeconds == 0 ? 0 : distanceNm * 3600 / elapsedSeconds;
  List<List<LatLng>> get segments => _segments
      .map((s) => List<LatLng>.unmodifiable(s))
      .toList(growable: false);
  List<LatLng> get guidance =>
      course == null ? [] : [position, ...route.skip(activeLeg + 1)];

  void playPause() {
    if (finished) return;
    playing = !playing;
    notifyListeners();
  }

  void tick(double seconds) {
    if (!playing ||
        finished ||
        !seconds.isFinite ||
        seconds <= 0 ||
        seconds > 60) {
      return;
    }
    elapsedSeconds += seconds;
    var remaining = simulatedSpeedKnots * 1852 / 3600 * seconds;
    while (remaining > 0 && _cursor < route.length - 1) {
      final target = route[_cursor + 1];
      final distance = guidanceDistance(_vessel, target);
      if (distance <= remaining) {
        _vessel = target;
        _cursor++;
        remaining -= distance;
      } else {
        final t = remaining / distance;
        _vessel = LatLng(
            _vessel.latitude + (target.latitude - _vessel.latitude) * t,
            _vessel.longitude + (target.longitude - _vessel.longitude) * t);
        remaining = 0;
      }
    }
    if (gpsGap) {
      _newSegment = true;
    } else {
      if (_newSegment) {
        _segments.add([_vessel]);
        _newSegment = false;
      } else {
        _metres += guidanceDistance(position, _vessel);
        _segments.last.add(_vessel);
      }
      position = _vessel;
      _lastFixAt = elapsedSeconds;
      activeLeg = guidanceLeg(position, route, activeLeg, 4);
      maximumSpeedKnots = simulatedSpeedKnots;
      if (_cursor == route.length - 1) {
        finished = true;
        playing = false;
      }
    }
    notifyListeners();
  }

  void skipTurns() {
    if (finished || gpsGap) return;
    final a = route[route.length - 2];
    final b = route.last;
    _vessel =
        LatLng((a.latitude + b.latitude) / 2, (a.longitude + b.longitude) / 2);
    position = _vessel;
    _cursor = route.length - 2;
    activeLeg = guidanceLeg(position, route, activeLeg, 4);
    _lastFixAt = elapsedSeconds;
    // A deliberate jump is a new segment, never invented travelled distance.
    _segments.add([position]);
    notifyListeners();
  }

  void simulateGpsGap() {
    if (!finished) {
      _gapUntil = elapsedSeconds + 20;
      notifyListeners();
    }
  }

  void stop() {
    playing = false;
    finished = true;
    notifyListeners();
  }

  void reset() {
    position = _vessel = route.first;
    _segments
      ..clear()
      ..add([route.first]);
    activeLeg = _cursor = 0;
    elapsedSeconds = _lastFixAt = _gapUntil = _metres = maximumSpeedKnots = 0;
    playing = finished = _newSegment = false;
    notifyListeners();
  }
}
