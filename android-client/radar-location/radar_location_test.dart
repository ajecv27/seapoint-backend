import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:seapoint/radar_location.dart';

class FakeLocation extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requested = LocationPermission.whileInUse;
  int reads = 0;
  LocationSettings? settings;
  DateTime timestamp = DateTime.now();
  double latitude = 17.08;
  double accuracy = 8;
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async => requested;
  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) async {
    reads++; settings = locationSettings;
    return Position(longitude: -61.77, latitude: latitude,
      timestamp: timestamp, accuracy: accuracy, altitude: 0,
      altitudeAccuracy: 0, heading: 0, headingAccuracy: 0,
      speed: 0, speedAccuracy: 0);
  }
}
void main() {
  late FakeLocation fake;
  setUp(() { fake = FakeLocation(); GeolocatorPlatform.instance = fake; });
  test('fresh high accuracy fixes are requested each time', () async {
    final first = await currentRadarLocation();
    expect(first.fix!['lat'],17.08);
    fake.latitude=17.09;
    expect((await currentRadarLocation()).fix!['lat'],17.09);
    expect(fake.reads,2);
    expect(fake.settings!.accuracy,LocationAccuracy.high);
    expect(fake.settings!.timeLimit,const Duration(seconds:20));
    expect(first.script,contains('seapointSetLocation'));
  });
  test('disabled service and permanently denied permission never request a fix', () async {
    fake.enabled=false;
    expect((await currentRadarLocation()).error,'disabled');
    fake.enabled=true;fake.permission=LocationPermission.deniedForever;
    expect((await currentRadarLocation()).error,'denied');
    expect(fake.reads,0);
  });
  test('first permission request can grant or deny location', () async {
    fake.permission=LocationPermission.denied;
    fake.requested=LocationPermission.denied;
    expect((await currentRadarLocation()).error,'denied');
    fake.requested=LocationPermission.whileInUse;
    expect((await currentRadarLocation()).fix,isNotNull);
    expect(fake.reads,1);
  });
  test('stale, future and invalid fixes cannot become current location', () async {
    fake.timestamp=DateTime.now().subtract(const Duration(minutes:2));
    expect((await currentRadarLocation()).error,'timeout');
    fake.timestamp=DateTime.now().add(const Duration(minutes:2));
    expect((await currentRadarLocation()).error,'timeout');
    fake.timestamp=DateTime.now();fake.latitude=double.nan;
    expect((await currentRadarLocation()).error,'timeout');
  });
  test('approximate fix preserves its accuracy instead of claiming precision', () async {
    fake.accuracy=1500;
    expect((await currentRadarLocation()).fix!['accuracy'],1500);
  });
}
