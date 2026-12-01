import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seapoint_demo/official_weather_feed.dart';
import 'package:seapoint_demo/uv_banner_colors.dart';
import 'package:seapoint_demo/weather_freshness.dart';

Map<String, dynamic> bulletin(DateTime now) => {
      'source_url': 'https://www.antiguamet.com/Daily_FCast.html',
      'status': 'ready',
      'stale': false,
      'fetched_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
      'checked_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
      'forecast': {
        'issued_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'valid_until': now.add(const Duration(hours: 12)).toIso8601String(),
        'synopsis': 'Drier air should bring more stable weather.',
        'high_c': 32,
        'low_c': 23,
        'marine_notice': 'Small craft operators should exercise caution.',
      },
    };

Map<String, dynamic> weather(DateTime now) {
  final local = now.toUtc().subtract(const Duration(hours: 4));
  final stamp = local.toIso8601String().substring(0, 13);
  return {
    'utc_offset_seconds': -14400,
    'current': {
      'time': '$stamp:00',
      'temperature_2m': 28,
      'apparent_temperature': 30,
      'relative_humidity_2m': 75,
      'weather_code': 1,
      'wind_speed_10m': 12,
      'wind_direction_10m': 90,
      'wind_gusts_10m': 18
    },
    'daily': {
      'time': [stamp.substring(0, 10)],
      'temperature_2m_max': [31],
      'temperature_2m_min': [25]
    },
    'hourly': {
      'time': ['$stamp:00'],
      'uv_index': [7.2],
      'wind_speed_10m': [12],
      'wind_direction_10m': [90],
      'wind_gusts_10m': [18]
    },
  };
}

void main() {
  test('validity and original source clocks survive a cache round trip', () {
    final now = DateTime.utc(2026, 12, 1, 16);
    final report = OfficialWeatherReport.fromJson(bulletin(now));
    final restored = OfficialWeatherReport.fromJson(
        jsonDecode(report.encode()) as Map<String, dynamic>);
    expect(restored.issuedAt, now.subtract(const Duration(hours: 1)));
    expect(restored.checkedAt, now.subtract(const Duration(minutes: 5)));
    expect(restored.isValidAt(now), isTrue);
    expect(restored.isValidAt(restored.validUntil), isFalse);
    expect(
        restored
            .isValidAt(restored.issuedAt.subtract(const Duration(seconds: 1))),
        isFalse);
    expect(restored.highC, 32);
  });

  test('invalid official weather cannot establish a fresh report', () {
    final source = bulletin(DateTime.utc(2026, 12, 1, 16));
    expect(
        () => OfficialWeatherReport.fromJson(
            {...source, 'source_url': 'https://example.com'}),
        throwsFormatException);
    expect(() => OfficialWeatherReport.fromJson({...source, 'forecast': {}}),
        throwsFormatException);
  });

  test('unzoned provider time uses Antigua offset and explicit UTC stays UTC',
      () {
    final now = DateTime.utc(2026, 12, 1, 16);
    expect(forecastValidTime(weather(now)), now);
    expect(
        forecastValidTime({
          'current': {'time': '2026-12-01T16:00Z'},
          'utc_offset_seconds': -14400
        }),
        now);
    expect(
        forecastValidTime({
          'current': {'time': '2026-12-01T12:00'}
        }),
        isNull);
  });

  test(
      'saved and failed data retain update time and expired data stays explicit',
      () {
    final now = DateTime.utc(2026, 12, 1, 16);
    final original = now.subtract(const Duration(minutes: 20));
    final saved = WeatherDataStatus(
        name: 'Weather',
        checkedAt: original,
        validAt: original,
        saved: true,
        failed: true);
    expect(saved.textAt(now),
        contains('Saved forecast ${weatherClock(original)}'));
    expect(saved.textAt(now.add(const Duration(hours: 3))),
        contains('Out of date'));
    expect(const WeatherDataStatus(name: 'Marine').textAt(now),
        contains('Unavailable'));
  });

  test('UV level colors have readable text across all existing risk levels',
      () {
    for (final label in [
      'Low',
      'Moderate',
      'High',
      'Very high',
      'Extreme',
      'Unavailable'
    ]) {
      final colors = uvBannerColorsForLabel(label);
      final values = [
        colors.background.computeLuminance(),
        colors.foreground.computeLuminance()
      ]..sort();
      expect((values[1] + .05) / (values[0] + .05), greaterThanOrEqualTo(4.5));
    }
    expect(uvBannerColorsForLabel('Low').background, const Color(0xFF2E7D32));
    expect(uvBannerColorsForLabel('Very high').background,
        const Color(0xFFC62828));
  });
}
