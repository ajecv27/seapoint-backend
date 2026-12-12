import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seapoint_demo/official_dashboard_client.dart';
import 'package:seapoint_demo/plain_weather_synopsis.dart';

Map<String, dynamic> snapshot(DateTime now, {Duration age = Duration.zero}) {
  final checked = now.subtract(age).toIso8601String();
  return {
    'schema_version': 1, 'country_code': 'AG', 'country_name': 'Antigua and Barbuda',
    'published_at': checked,
    'weather': {'country_code': 'AG', 'source_url': 'https://www.antiguamet.com/Daily_FCast.html',
      'status': 'ready', 'stale': false, 'checked_at': checked, 'fetched_at': checked,
      'forecast': {'issued_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'valid_until': now.add(const Duration(hours: 12)).toIso8601String(),
        'high_c': 32, 'low_c': 23, 'synopsis': 'Showers are possible.',
        'marine_notice': 'A small craft advisory remains in effect.'}},
    'alerts': {'country_code': 'AG', 'status': 'ready', 'alerts': ['Small Craft Advisory'],
      'checked_at': checked, 'links': {}, 'checked': {'bulletin:marine': {
        'state': 'active', 'alerts': ['Small Craft Advisory'], 'checked_at': checked,
        'fresh_until': now.add(const Duration(hours: 12)).toIso8601String(),
      }}},
  };
}

void main() {
  for (final issue in ['incomplete', 'expired', 'cached', 'unknown']) {
    test('fresh weather with $issue alert checks refreshes live coverage', () async {
      final now = DateTime.utc(2026, 12, 12, 15);
      final body = snapshot(now);
      body['alerts']['alerts'] = [];
      body['alerts']['checked']['bulletin:marine']['state'] = 'inactive';
      body['alerts']['checked']['bulletin:marine']['alerts'] = [];
      if (issue != 'incomplete') {
        body['alerts']['checked']['cap:feed'] = {
          'state': issue == 'unknown' ? 'unknown' : 'inactive',
          'cached': issue == 'cached',
          'alerts': [], 'checked_at': now.toIso8601String(),
          'fresh_until': now.add(Duration(minutes: issue == 'expired' ? -1 : 5)).toIso8601String(),
        };
      } else {
        body['alerts']['status'] = 'partial';
      }
      var liveReads = 0;
      final client = OfficialDashboardClient(MockClient((request) async {
        if (request.url.host == 'raw.githubusercontent.com') {
          return http.Response(jsonEncode(body), 200);
        }
        liveReads++;
        return http.Response(jsonEncode({
          'status': 'ready', 'alerts': [], 'checked_at': now.toIso8601String(),
          'checked': {'cap:feed': {'state': 'inactive', 'alerts': [],
            'checked_at': now.toIso8601String(),
            'fresh_until': now.add(const Duration(minutes: 5)).toIso8601String()}},
        }), 200);
      }), clock: () => now, checkMetOffice: false);
      final alerts = jsonDecode((await client.alerts('AG')).body) as Map;
      expect(liveReads, 1);
      expect(alerts['status'], 'ready');
      expect(alerts['alerts'], isEmpty);
      expect(alerts['snapshot_saved'], isNot(true));
    });
  }
  test('a fresh public snapshot paints both cards without waking the server', () async {
    final now = DateTime.utc(2026, 12, 2, 14);
    final requests = <Uri>[];
    final httpClient = MockClient((request) async {
      requests.add(request.url);
      return http.Response(jsonEncode(snapshot(now)), 200);
    });
    final client = OfficialDashboardClient(httpClient, clock: () => now, checkMetOffice: false);
    final results = await Future.wait([client.weather('AG'), client.alerts('AG')]);
    expect(results.length, 2);
    expect(requests.length, 1);
    expect(requests.single.host, 'raw.githubusercontent.com');
    expect(requests.single.path, contains('/weather-data/AG/latest.json'));
  });

  test('a later read gets a new bulletin and 304 never rewrites its source clocks', () async {
    var now = DateTime.utc(2026, 12, 2, 14);
    var body = snapshot(now);
    var unchanged = false;
    final httpClient = MockClient((request) async => unchanged
        ? http.Response('', 304)
        : http.Response(jsonEncode(body), 200, headers: {'etag': 'issue'}));
    final client = OfficialDashboardClient(httpClient, clock: () => now, checkMetOffice: false);
    final first = await client.weather('AG');
    now = now.add(const Duration(minutes: 1)); unchanged = true;
    final same = await client.weather('AG');
    expect(same.checkedAt, first.checkedAt);
    expect(same.issuedAt, first.issuedAt);
    now = now.add(const Duration(minutes: 1)); unchanged = false;
    body = snapshot(now);
    (body['weather'] as Map)['forecast']['issued_at'] = now.toIso8601String();
    (body['weather'] as Map)['forecast']['synopsis'] = 'Dry weather is expected.';
    final next = await client.weather('AG');
    expect(next.synopsis, 'Dry weather is expected.');
    expect(next.issuedAt.isAfter(first.issuedAt), isTrue);
  });

  test('an outage keeps a valid published warning with honest source age', () async {
    final now = DateTime.utc(2026, 12, 2, 14);
    final body = snapshot(now, age: const Duration(minutes: 20));
    final httpClient = MockClient((request) async => request.url.host == 'raw.githubusercontent.com'
        ? http.Response(jsonEncode(body), 200) : http.Response('{}', 503));
    final client = OfficialDashboardClient(httpClient, clock: () => now, checkMetOffice: false);
    var displayedBeforeFallback = false;
    final weather = await client.weather('AG', onSaved: (_) => displayedBeforeFallback = true);
    final response = await client.alerts('AG');
    final alerts = jsonDecode(response.body) as Map;
    expect(displayedBeforeFallback, isTrue);
    expect(weather.serverSaved, isTrue);
    expect(weather.checkedAt, now.subtract(const Duration(minutes: 20)));
    expect(alerts['alerts'], ['Small Craft Advisory']);
    expect(alerts['status'], 'partial');
    expect(alerts['snapshot_saved'], isTrue);
    expect(alerts['checked']['bulletin:marine']['state'], 'unknown');
    expect(alerts['checked']['bulletin:marine']['checked_at'],
        now.subtract(const Duration(minutes: 20)).toIso8601String());
  });

  test('country mismatch and unsupported countries never show Antigua data', () async {
    final now = DateTime.utc(2026, 12, 2, 14);
    final body = snapshot(now)..['country_code'] = 'BB';
    expect(() => PublishedOfficialDashboard.fromJson(body, country: 'AG', now: now), throwsFormatException);
    var calls = 0;
    final client = OfficialDashboardClient(MockClient((request) async {
      calls++; return http.Response(jsonEncode(snapshot(now)), 200);
    }), clock: () => now, checkMetOffice: false);
    await expectLater(client.weather('BB'), throwsFormatException);
    expect(calls, 0);
  });

  test('crossing bulletin expiry defeats the short request memo too', () async {
    var now = DateTime.utc(2026, 12, 2, 14);
    final body = snapshot(now);
    body['weather']['forecast']['valid_until'] = now.add(const Duration(seconds: 5)).toIso8601String();
    final client = OfficialDashboardClient(MockClient((request) async => request.url.host == 'raw.githubusercontent.com'
        ? http.Response(jsonEncode(body), 200) : http.Response('{}', 503)), clock: () => now, checkMetOffice: false);
    await client.weather('AG');
    now = now.add(const Duration(seconds: 6));
    await expectLater(client.weather('AG'), throwsFormatException);
  });

  test('an expired no-alert proof cannot turn into a current all-clear', () {
    final now = DateTime.utc(2026, 12, 2, 14);
    final body = snapshot(now);
    body['alerts']['alerts'] = [];
    body['alerts']['checked'] = {'cap:feed': {'state': 'inactive',
      'checked_at': now.toIso8601String(),
      'fresh_until': now.subtract(const Duration(seconds: 1)).toIso8601String()}};
    final value = PublishedOfficialDashboard.fromJson(body, country: 'AG', now: now).alertsAt(now);
    expect(value['status'], 'partial');
    expect(value['coverage']['sources_unknown'], 1);
  });

  test('a new publication wrapper cannot freshen an old source check', () {
    final now = DateTime.utc(2026, 12, 2, 14);
    final body = snapshot(now);
    body['weather']['checked_at'] = now.subtract(const Duration(minutes: 20)).toIso8601String();
    final value = PublishedOfficialDashboard.fromJson(body, country: 'AG', now: now);
    expect(value.isFreshAt(now), isFalse);
    expect(value.weather.checkedAt, now.subtract(const Duration(minutes: 20)));
  });

  test('cached technical text becomes a complete plain explanation', () {
    const current = 'Available low-level moisture pockets moving across the region on the prevailing moderate winds could trigger shower activity.';
    expect(plainWeatherSynopsis(current), 'Showers are possible as moderate winds bring in moist air.');
    const hazard = 'Hurricane Tammy may bring heavy rain to Barbuda at 6 pm. A hurricane watch remains in effect.';
    expect(plainWeatherSynopsis(hazard), hazard);
    expect(plainWeatherSynopsis('If moisture pockets increase, showers may occur in Antigua only.'),
        'If patches of moist air increase, showers may occur in Antigua only.');
  });
}
