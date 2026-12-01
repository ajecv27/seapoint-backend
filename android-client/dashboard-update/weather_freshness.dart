import 'package:flutter/material.dart';

/// Open-Meteo's unzoned times use its declared UTC offset, not phone time.
DateTime? forecastValidTime(Map<String, dynamic> data) {
  final current = data['current'];
  if (current is! Map || current['time'] is! String) return null;
  final text = current['time'] as String;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  if (RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(text)) return parsed.toUtc();
  final offset = data['utc_offset_seconds'];
  if (offset is! num || !offset.isFinite || offset.abs() > 14 * 3600) {
    return null;
  }
  return DateTime.utc(parsed.year, parsed.month, parsed.day, parsed.hour,
          parsed.minute, parsed.second)
      .subtract(Duration(seconds: offset.toInt()));
}

String weatherClock(DateTime? value) {
  if (value == null) return 'time unavailable';
  final local = value.toUtc().subtract(const Duration(hours: 4));
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  return '$hour:${local.minute.toString().padLeft(2, '0')} '
      '${local.hour < 12 ? 'AM' : 'PM'} · ${local.day}/${local.month}';
}

class WeatherDataStatus {
  const WeatherDataStatus(
      {required this.name,
      this.checkedAt,
      this.validAt,
      this.saved = false,
      this.failed = false,
      this.loading = false});
  final String name;
  final DateTime? checkedAt;
  final DateTime? validAt;
  final bool saved;
  final bool failed;
  final bool loading;

  bool isOldAt(DateTime now) =>
      checkedAt == null ||
      validAt == null ||
      now.difference(checkedAt!) > const Duration(hours: 2) ||
      now.difference(validAt!) > const Duration(hours: 2) ||
      validAt!.difference(now) > const Duration(minutes: 30) ||
      checkedAt!.difference(now) > const Duration(minutes: 2);

  String textAt(DateTime now) {
    if (checkedAt == null) {
      return '$name · ${loading ? 'Updating…' : 'Unavailable — pull down to retry'}';
    }
    final status = isOldAt(now)
        ? 'Out of date'
        : failed || saved
            ? 'Saved forecast'
            : 'Updated';
    return '$name · $status ${weatherClock(checkedAt)}${loading ? ' · Updating…' : failed ? ' · Update unavailable' : ''}';
  }
}

class WeatherFreshnessBanner extends StatelessWidget {
  const WeatherFreshnessBanner(
      {super.key,
      required this.weather,
      required this.marine,
      required this.now});
  final WeatherDataStatus weather;
  final WeatherDataStatus marine;
  final DateTime now;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Tooltip(
          message: 'Open-Meteo forecast data. All times are Antigua time.\n'
              'Weather valid for: ${weatherClock(weather.validAt)}\n'
              'Marine valid for: ${weatherClock(marine.validAt)}\n'
              'Saved forecasts keep their original update times.',
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
                padding: EdgeInsets.only(top: 2, right: 6),
                child: Icon(Icons.update, size: 15, color: Color(0xFF52707C))),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  for (final source in [weather, marine])
                    Text(source.textAt(now),
                        style: TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            color: source.failed ||
                                    source.checkedAt != null &&
                                        source.isOldAt(now)
                                ? const Color(0xFF935100)
                                : const Color(0xFF52707C))),
                ])),
          ]),
        ),
      );
}
