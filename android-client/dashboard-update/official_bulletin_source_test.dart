import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seapoint_demo/official_bulletin_source.dart';
import 'package:seapoint_demo/official_dashboard_client.dart';
import 'package:seapoint_demo/plain_weather_synopsis.dart';
import 'official_dashboard_client_test.dart' as published;

String metBulletin(DateTime now, {DateTime? issued, DateTime? valid,
    String synopsis = 'Low level cloud patches and pockets of moisture will continue to support brief passing showers across the Leeward Islands and British Virgin Islands.',
    String marine = 'The small craft advisory remains in effect.'}) {
  final stamp = (issued ?? now.subtract(const Duration(hours: 1))).toUtc().subtract(const Duration(hours: 4));
  final limit = (valid ?? now.add(const Duration(hours: 12))).toUtc().subtract(const Duration(hours: 4));
  String time(DateTime t) => '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
  const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
  return '<html><body>Antigua &amp; Barbuda National Forecast<br>'
      'Valid up to ${time(limit)} tomorrow ${limit.day}th ${months[limit.month - 1]} ${limit.year}.'
      '<table><tr><td>High</td><td>31<sup>o</sup>C</td></tr>'
      '<tr><td>Low</td><td>24&deg;C</td></tr></table>'
      '<p>Synopsis: $synopsis</p><p>Weather today: Partly cloudy with a 60 percent chance of showers.</p>'
      '<p>Weather tonight: Brief showers.</p><p>Winds: East at 12 to 18 mph.</p>'
      '<p>Seas: 1.5 to 2.1 metres. $marine</p><p>Rainfall to date this month: 2.1 mm.</p>'
      '<p>Forecast issued at ${time(stamp)},BOT on ${stamp.day}/${stamp.month}/${stamp.year}</p>'
      '</body><script>Forecast issued at 1 am UTC on 1/1/2000</script></html>';
}

void main() {
  test('new jargon in unfamiliar wording keeps the weather system, place and time', () {
    expect(plainWeatherSynopsis('A tropical wave near Barbuda may increase low level pockets '
        'of moisture in a moderate to fresh wind flow at 6 pm.'),
      'A tropical wave near Barbuda may increase patches of moist air in moderate to brisk winds at 6 pm.');
  });
  test('December 4 source gives current temperatures, coastal advisory and a plain local synopsis', () {
    final now = DateTime.utc(2026, 12, 4, 14);
    const source = 'An increase in low level pockets of moisture moving across the area on a '
        'moderate to fresh wind flow will maintain a heightened chance for shower '
        'activity over and around the islands frequently during the next 24 hours.';
    const expected = 'Frequent showers are more likely over and around the islands during '
        'the next 24 hours, with moderate to brisk winds.';
    final report = parseMetOfficeBulletin(metBulletin(now,
      issued: DateTime.utc(2026, 12, 4, 9, 47), valid: DateTime.utc(2026, 12, 5, 12),
      synopsis: source, marine: 'Therefore a small craft advisory remains in effect '
          'mainly for coastal waters east and north of the islands.')
        .replaceAll('24&deg;C', '23&deg;C'), now);
    expect(report.highC, 31); expect(report.lowC, 23);
    expect(report.issuedAt, DateTime.utc(2026, 12, 4, 9, 47));
    expect(report.validUntil, DateTime.utc(2026, 12, 5, 12));
    expect(report.forecast['source_synopsis'], source);
    expect(report.synopsis, expected);
    expect(mergeNationalMarineAlerts(report, {})['alerts'], ['Small Craft Advisory']);
    expect(report.marineNotice, contains('east and north'));
  });
  final now = DateTime.utc(2026, 12, 3, 13);
  test('direct source preserves actual clocks, temperatures and the complete marine notice', () {
    final report = parseMetOfficeBulletin(metBulletin(now), now);
    expect(report.issuedAt, now.subtract(const Duration(hours: 1)));
    expect(report.validUntil, now.add(const Duration(hours: 12)));
    expect(report.highC, 31); expect(report.lowC, 24);
    expect(report.marineNotice, 'The small craft advisory remains in effect.');
    expect(report.synopsis, 'Brief passing showers will continue across the Leeward Islands and British Virgin Islands.');
    expect(report.forecast['source_synopsis'], startsWith('Low level cloud patches'));
    expect(report.checkedAt, now); expect(report.serverSaved, isFalse);
  });
  test('expired, future, wrong-country and invalid date source pages cannot appear current', () {
    for (final html in [metBulletin(now, valid: now),
      metBulletin(now, issued: now.add(const Duration(minutes: 1))),
      metBulletin(now).replaceAll('Antigua &amp; Barbuda', 'Another Country'),
      metBulletin(now).replaceAll('3/12/2026', '32/12/2026'),
      '<script>${metBulletin(now)}</script>']) {
      expect(() => parseMetOfficeBulletin(html, now), throwsFormatException);
    }
  });
  test('one direct read supplies current weather and an advisory before a sleeping server responds', () async {
    var sourceReads = 0; var shown = false;
    final backend = Completer<http.Response>();
    final client = OfficialDashboardClient(MockClient((request) async {
      if (request.url.host == 'www.antiguamet.com') {sourceReads++; return http.Response(metBulletin(now), 200);}
      if (request.url.host == 'raw.githubusercontent.com') return http.Response('{}', 503);
      return backend.future;
    }), clock: () => now);
    final weather = client.weather('AG');
    final alerts = client.alerts('AG', onSaved: (response) {
      final data = jsonDecode(response.body);
      expect(data['alerts'], ['Small Craft Advisory']); expect(data['status'], 'partial'); shown = true;
    });
    expect((await weather).highC, 31);
    await Future<void>.delayed(Duration.zero);
    expect(shown, isTrue); expect(sourceReads, 1);
    backend.complete(http.Response(jsonEncode({'status': 'ready', 'alerts': ['Hurricane Warning'],
      'checked': {'cap:feed': {'state': 'active', 'alerts': ['Hurricane Warning'],
        'checked_at': now.toIso8601String()}},
      'alert_sources': {'Hurricane Warning': 'cap:feed'}}), 200));
    expect((jsonDecode((await alerts).body)['alerts'] as List).toSet(), {'Hurricane Warning', 'Small Craft Advisory'});
  });
  test('a national bulletin without an advisory alone never becomes a complete all-clear', () {
    final report = parseMetOfficeBulletin(metBulletin(now, marine: 'Seas are slight.'), now);
    final result = mergeNationalMarineAlerts(report, {});
    expect(result['alerts'], isEmpty); expect(result['status'], 'partial');
  });
  test('negative and cancelled marine declarations cannot create active advisories', () {
    for (final notice in ['No small craft advisory is active.',
      'A small craft advisory is not in effect.', 'The small craft advisory has been cancelled.']) {
      final report = parseMetOfficeBulletin(metBulletin(now, marine: notice), now);
      final result = mergeNationalMarineAlerts(report, {'status': 'ready', 'alerts': []});
      expect(result['alerts'], isEmpty); expect(result['status'], 'partial');
    }
  });
  test('a new national declaration clears only that source and keeps independent warnings', () {
    final report = parseMetOfficeBulletin(metBulletin(now, marine: 'Seas are slight.'), now);
    final full = published.snapshot(now)['alerts'] as Map<String, dynamic>;
    full['alert_sources'] = {'Small Craft Advisory': 'bulletin:marine', 'Hurricane Warning': 'cap:feed'};
    full['alerts'].add('Hurricane Warning');
    final result = mergeNationalMarineAlerts(report, full);
    expect(result['alerts'], ['Hurricane Warning']);
    expect(result['checked']['bulletin:marine']['state'], 'inactive');
  });
  test('timeouts and pending responses retry automatically within the same opening request', () async {
    var requests = 0;
    final data = published.snapshot(now)['weather'];
    final client = OfficialDashboardClient(MockClient((request) async {
      if (request.url.path != '/official-weather') return http.Response('{}', 503);
      requests++;
      if (requests == 1) throw TimeoutException('server waking');
      if (requests == 2) return http.Response('{}', 202);
      return http.Response(jsonEncode(data), 200);
    }), clock: () => now, checkMetOffice: false, pause: (_) async {});
    expect((await client.weather('AG')).highC, 32); expect(requests, 3);
  });
  test('resume and manual refresh bypass the short memo without changing source clocks', () async {
    var reads = 0; var issue = now.subtract(const Duration(hours: 1));
    final client = OfficialDashboardClient(MockClient((_) async {
      reads++; return http.Response(metBulletin(now, issued: issue), 200);
    }), clock: () => now);
    final original = await client.weather('AG');
    issue = now;
    expect((await client.weather('AG')).issuedAt, original.issuedAt);
    client.requestFresh('AG');
    expect((await client.weather('AG')).issuedAt, now); expect(reads, 2);
  });
  test('source timeout and gateway failure recover automatically in one shared opening read', () async {
    var sourceReads = 0;
    final delays = <Duration>[];
    final client = OfficialDashboardClient(MockClient((request) async {
      if (request.url.host == 'www.antiguamet.com') {
        sourceReads++;
        expect(request.headers['Cache-Control'], 'no-cache');
        expect(request.url.queryParameters['seapoint_check'], endsWith('-${sourceReads - 1}'));
        if (sourceReads == 1) throw TimeoutException('temporary source timeout');
        if (sourceReads == 2) return http.Response('{}', 502);
        return http.Response(metBulletin(now, issued: now), 200);
      }
      return http.Response(jsonEncode(published.snapshot(now)), 200);
    }), clock: () => now, pause: (delay) async { delays.add(delay); });
    final weather = client.weather('AG');
    final alerts = client.alerts('AG');
    final report = await weather;
    expect(report.issuedAt, now);
    expect(report.checkedAt, now);
    expect(jsonDecode((await alerts).body)['alerts'], contains('Small Craft Advisory'));
    expect(sourceReads, 3);
    expect(delays, [const Duration(seconds: 1), const Duration(seconds: 2)]);
  });
  test('persistent source outage stops retrying and retains honest saved source times', () async {
    var sourceReads = 0;
    final body = published.snapshot(now, age: const Duration(minutes: 20));
    final client = OfficialDashboardClient(MockClient((request) async {
      if (request.url.host == 'www.antiguamet.com') {sourceReads++; return http.Response('{}', 503);}
      if (request.url.host == 'raw.githubusercontent.com') return http.Response(jsonEncode(body), 200);
      return http.Response('{}', 503);
    }), clock: () => now, pause: (_) async {});
    final weather = await client.weather('AG');
    expect(sourceReads, 3);
    expect(weather.serverSaved, isTrue);
    expect(weather.checkedAt, now.subtract(const Duration(minutes: 20)));
    expect(weather.issuedAt, DateTime.parse(body['weather']['forecast']['issued_at']));
  });
  test('an older source response is retried before it can replace the known issue', () async {
    var sourceReads = 0;
    var older = false;
    final client = OfficialDashboardClient(MockClient((request) async {
      sourceReads++;
      return http.Response(metBulletin(now,
          issued: older && sourceReads < 4 ? now.subtract(const Duration(hours: 2)) : now), 200);
    }), clock: () => now, pause: (_) async {});
    final first = await client.weather('AG');
    older = true;client.requestFresh('AG');
    final next = await client.weather('AG');
    expect(sourceReads, 4);
    expect(next.issuedAt, first.issuedAt);
    expect(next.checkedAt, now);
  });

}
