import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'official_weather_feed.dart';
import 'official_bulletin_source.dart';

const officialCountryNames = {'AG': 'Antigua and Barbuda'};

/// A public source snapshot is a fast first read; its original source clocks
/// and country identity remain authoritative, including during an outage.
class PublishedOfficialDashboard {
  PublishedOfficialDashboard._(this.country, this.publishedAt, this.weather, this.alerts);
  final String country;
  final DateTime publishedAt;
  final OfficialWeatherReport weather;
  final Map<String, dynamic> alerts;

  factory PublishedOfficialDashboard.fromJson(Map<String, dynamic> data,
      {required String country, required DateTime now}) {
    if (!officialCountryNames.containsKey(country) || data['schema_version'] != 1 ||
        data['country_code'] != country || data['country_name'] != officialCountryNames[country]) {
      throw const FormatException('Official bulletin country mismatch');
    }
    final published = DateTime.tryParse(data['published_at']?.toString() ?? '')?.toUtc();
    if (published == null || published.difference(now) > const Duration(minutes: 2) ||
        now.difference(published) > const Duration(hours: 48)) {
      throw const FormatException('Invalid bulletin publication clock');
    }
    final rawWeather = data['weather'];
    final rawAlerts = data['alerts'];
    if (rawWeather is! Map<String, dynamic> || rawAlerts is! Map<String, dynamic> ||
        rawWeather['country_code'] != country || rawAlerts['country_code'] != country ||
        rawAlerts['checked'] is! Map || (rawAlerts['checked'] as Map).isEmpty ||
        rawAlerts['alerts'] is! List ||
        (rawAlerts['alerts'] as List).any((value) => value is! String || value.trim().isEmpty) ||
        !const ['ready', 'partial', 'unavailable'].contains(rawAlerts['status'])) {
      throw const FormatException('Incomplete official country snapshot');
    }
    final weather = OfficialWeatherReport.fromJson(rawWeather);
    if (!weather.isValidAt(now)) throw const FormatException('Official bulletin is outside validity');
    return PublishedOfficialDashboard._(country, published, weather,
        Map.unmodifiable(rawAlerts));
  }

  bool isFreshAt(DateTime now) {
    final checked = weather.checkedAt;
    return now.difference(publishedAt) < const Duration(minutes: 5) &&
        checked != null && now.difference(checked) < const Duration(minutes: 10) &&
        checked.difference(now) <= const Duration(minutes: 2) && !weather.serverSaved;
  }

  OfficialWeatherReport savedWeather() => OfficialWeatherReport.fromJson({
    ...weather.json, 'stale': true,
  });

  Map<String, dynamic> alertsAt(DateTime now, {bool saved = false}) {
    final checked = alerts['checked'] as Map;
    var stale = saved;
    final checks = <String, dynamic>{};
    for (final entry in checked.entries) {
      if (entry.value is! Map) { stale = true; continue; }
      final value = Map<String, dynamic>.from(entry.value as Map);
      final stamp = DateTime.tryParse(value['checked_at']?.toString() ?? '')?.toUtc();
      final limit = DateTime.tryParse(value['fresh_until']?.toString() ?? '')?.toUtc();
      if (saved || value['cached'] == true ||
          !const ['active', 'inactive'].contains(value['state']) ||
          stamp == null || now.difference(stamp) > const Duration(minutes: 10) ||
          stamp.difference(now) > const Duration(minutes: 2) ||
          limit != null && !now.isBefore(limit)) {
        stale = true;
        value['cached'] = true;
        value['state'] = 'unknown';
        value['active'] = false;
      }
      checks[entry.key.toString()] = value;
    }
    final verified = checks.values.where((value) => value is Map &&
        value['state'] != 'unknown' && value['cached'] != true).length;
    return {...alerts, 'checked': checks,
      'coverage': {'sources_total': checks.length, 'sources_verified': verified,
        'sources_unknown': checks.length - verified},
      if (stale) 'status': 'partial', 'snapshot_saved': stale,
    };
  }
}

/// Weather and alerts share one small country snapshot request. A slow alert
/// source never blocks the separate weather response or dashboard rendering.
class OfficialDashboardClient {
  OfficialDashboardClient(this.client, {DateTime Function()? clock,
      this.checkMetOffice = true, Future<void> Function(Duration)? pause})
      : clock = clock ?? DateTime.now,
        pause = pause ?? Future<void>.delayed;
  final http.Client client;
  final DateTime Function() clock;
  final bool checkMetOffice;
  final Future<void> Function(Duration) pause;
  final _directPending = <String, Future<OfficialWeatherReport?>>{};
  final _directRecent = <String, OfficialWeatherReport?>{};
  final _directRequested = <String, DateTime>{};
  final _pending = <String, Future<PublishedOfficialDashboard?>>{};
  final _recent = <String, PublishedOfficialDashboard?>{};
  final _requested = <String, DateTime>{};
  final _etags = <String, String>{};
  final _bodies = <String, Map<String, dynamic>>{};

  void requestFresh(String country) {
    _country(country);
    _directRequested.remove(country);
    _requested.remove(country);
  }

  void _country(String code) {
    if (!officialCountryNames.containsKey(code)) {
      throw const FormatException('No official provider for selected country');
    }
  }

  Future<OfficialWeatherReport?> _direct(String country) {
    _country(country);
    if (!checkMetOffice) return Future.value(null);
    final pending = _directPending[country];
    if (pending != null) return pending;
    final last = _directRequested[country], old = _directRecent[country];
    if (last != null && clock().difference(last) < const Duration(seconds: 20)) {
      return Future.value(old?.isValidAt(clock()) == true ? old : null);
    }
    final task = _readDirect(country);
    _directPending[country] = task;
    task.whenComplete(() => _directPending.remove(country));
    return task;
  }

  Future<OfficialWeatherReport?> _readDirect(String country) async {
    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          final uri = Uri.parse(metOfficeBulletinUrl).replace(queryParameters: {
            'seapoint_check': '${clock().toUtc().millisecondsSinceEpoch}-$attempt',
          });
          final response = await client.get(uri, headers: {'Cache-Control': 'no-cache'})
              .timeout(const Duration(seconds: 8));
          if (response.statusCode != 200) {
            if (!const [408, 429, 500, 502, 503, 504].contains(response.statusCode)) return null;
            throw StateError('Official source temporarily unavailable');
          }
          final value = parseMetOfficeBulletin(utf8.decode(response.bodyBytes, allowMalformed: true), clock());
          final old = _directRecent[country];
          if (old != null && old.isValidAt(clock()) && value.issuedAt.isBefore(old.issuedAt)) {
            throw StateError('Official source returned an older issue');
          }
          _directRecent[country] = value;
          return value;
        } on FormatException {
          return null;
        } catch (_) {
          if (attempt < 2) await pause(Duration(seconds: attempt + 1));
        }
      }
      return null;
    } finally {
      _directRequested[country] = clock();
    }
  }

  Future<http.Response> _server(String path) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final response = await client.get(Uri.parse(
            'https://seapoint-backend.onrender.com/$path'))
            .timeout(const Duration(seconds: 12));
        if (const [202, 502, 504].contains(response.statusCode)) {
          throw TimeoutException('Official service is starting');
        }
        return response;
      } on TimeoutException {
        if (attempt == 2) rethrow;
      } on http.ClientException {
        if (attempt == 2) rethrow;
      }
      await pause(const Duration(seconds: 2));
    }
    throw StateError('Official service did not finish');
  }

  Future<PublishedOfficialDashboard?> _snapshot(String country) {
    _country(country);
    final pending = _pending[country];
    if (pending != null) return pending;
    final last = _requested[country];
    if (last != null && clock().difference(last) < const Duration(seconds: 20)) {
      final old = _recent[country];
      return Future.value(old != null && old.weather.isValidAt(clock()) ? old : null);
    }
    final task = _readSnapshot(country);
    _pending[country] = task;
    task.whenComplete(() => _pending.remove(country));
    return task;
  }

  Future<PublishedOfficialDashboard?> _readSnapshot(String country) async {
    try {
      final now = clock().toUtc();
      final uri = Uri.parse('https://raw.githubusercontent.com/ajecv27/seapoint-backend/'
          'weather-data/$country/latest.json').replace(queryParameters: {
        'v': '${now.millisecondsSinceEpoch ~/ 60000}',
      });
      final response = await client.get(uri, headers: {
        if (_etags[country] != null) 'If-None-Match': _etags[country]!,
      }).timeout(const Duration(seconds: 5));
      Map<String, dynamic>? data;
      if (response.statusCode == 304) {
        data = _bodies[country];
      } else if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      }
      if (data == null) throw const FormatException('Published bulletin unavailable');
      final value = PublishedOfficialDashboard.fromJson(data, country: country, now: clock().toUtc());
      final old = _recent[country];
      if (old != null && old.weather.isValidAt(clock()) &&
          (value.publishedAt.isBefore(old.publishedAt) ||
           value.weather.issuedAt.isBefore(old.weather.issuedAt))) {
        return old;
      }
      _recent[country] = value;
      _bodies[country] = data;
      final etag = response.headers['etag'];
      if (etag != null) _etags[country] = etag;
      return value;
    } catch (_) {
      // Revalidate retained source validity, never the time of this failed read.
      final old = _recent[country];
      return old != null && old.weather.isValidAt(clock()) ? old : null;
    } finally {
      _requested[country] = clock();
    }
  }

  Future<OfficialWeatherReport> weather(String country,
      {void Function(OfficialWeatherReport)? onSaved}) async {
    final direct = await _direct(country);
    if (direct != null) return direct;
    final snapshot = await _snapshot(country);
    if (snapshot != null && snapshot.isFreshAt(clock())) return snapshot.weather;
    if (snapshot != null) onSaved?.call(snapshot.savedWeather());
    try {
      for (var attempt = 0; attempt < 5; attempt++) {
        final response = await _server('official-weather');
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['updating'] == true && attempt < 4) {
          await pause(const Duration(seconds: 2));
          continue;
        }
        if (response.statusCode != 200 && response.statusCode != 503) {
          throw StateError('Official weather HTTP ${response.statusCode}');
        }
        final report = OfficialWeatherReport.fromJson(
            data);
        if (!report.isValidAt(clock())) throw const FormatException('Official weather expired');
        return report;
      }
      throw StateError('Official bulletin still updating');
    } catch (_) {
      if (snapshot != null && snapshot.weather.isValidAt(clock())) return snapshot.savedWeather();
      rethrow;
    }
  }

  http.Response _alertResponse(PublishedOfficialDashboard snapshot, {bool saved = false}) {
    final data = snapshot.alertsAt(clock(), saved: saved);
    return http.Response(jsonEncode(data), 200, headers: {'content-type': 'application/json'});
  }

  Future<http.Response> alerts(String country,
      {void Function(http.Response)? onSaved}) async {
    final direct = await _direct(country);
    http.Response withNational(http.Response response) => direct == null ? response : http.Response(
        jsonEncode(mergeNationalMarineAlerts(direct, jsonDecode(response.body) as Map<String, dynamic>)),
        200, headers: {'content-type': 'application/json'});
    http.Response nationalOnly() => http.Response(jsonEncode(mergeNationalMarineAlerts(direct!, {})),
        200, headers: {'content-type': 'application/json'});
    if (direct != null) onSaved?.call(nationalOnly());
    final snapshot = await _snapshot(country);
    // Bulletin freshness cannot establish alert coverage: CAP and other
    // products have their own validity limits and can fail independently.
    if (snapshot != null && snapshot.isFreshAt(clock())) {
      final response = _alertResponse(snapshot);
      final coverage = jsonDecode(response.body) as Map<String, dynamic>;
      if (coverage['status'] == 'ready' && coverage['snapshot_saved'] != true) {
        return withNational(response);
      }
    }
    if (snapshot != null) onSaved?.call(withNational(_alertResponse(snapshot, saved: true)));
    try {
      final response = await _server('alerts');
      final data = jsonDecode(response.body);
      if (!const [200, 503].contains(response.statusCode) || data is! Map ||
          data['alerts'] is! List || data['checked'] is! Map || (data['checked'] as Map).isEmpty ||
          !const ['ready', 'partial', 'unavailable'].contains(data['status'])) {
        throw const FormatException('Official alert coverage is unavailable');
      }
      return withNational(response);
    } catch (_) {
      if (snapshot != null) return withNational(_alertResponse(snapshot, saved: true));
      if (direct != null) return nationalOnly();
      rethrow;
    }
  }
}
