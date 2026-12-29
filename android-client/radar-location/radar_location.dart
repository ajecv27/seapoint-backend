import 'dart:convert';
import 'package:geolocator/geolocator.dart';

class RadarLocationResult {
  RadarLocationResult.fix(Position position) : error = null, fix = {
    'lat': position.latitude,
    'lon': position.longitude,
    'accuracy': position.accuracy,
    'timestamp': position.timestamp.millisecondsSinceEpoch,
  };
  const RadarLocationResult.error(this.error) : fix = null;
  final String? error;
  final Map<String, num>? fix;
  String get script => fix != null
      ? 'window.seapointSetLocation && window.seapointSetLocation(${jsonEncode(fix)});'
      : 'window.seapointLocationError && window.seapointLocationError(${jsonEncode(error)});';
}

/// Request a fresh foreground fix. Never use a saved forecast-place coordinate
/// or last-known device position as the user's current location.
Future<RadarLocationResult> currentRadarLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const RadarLocationResult.error('disabled');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return const RadarLocationResult.error('denied');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    final age = DateTime.now().difference(position.timestamp);
    if (age > const Duration(seconds: 30) || age < const Duration(seconds: -5) ||
        !position.latitude.isFinite || !position.longitude.isFinite ||
        position.latitude.abs() > 90 || position.longitude.abs() > 180 ||
        !position.accuracy.isFinite || position.accuracy < 0) {
      return const RadarLocationResult.error('timeout');
    }
    return RadarLocationResult.fix(position);
  } on PermissionDeniedException {
    return const RadarLocationResult.error('denied');
  } on LocationServiceDisabledException {
    return const RadarLocationResult.error('disabled');
  } catch (_) {
    return const RadarLocationResult.error('timeout');
  }
}
