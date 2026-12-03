import 'dart:convert';
import 'official_weather_feed.dart';
import 'plain_weather_synopsis.dart';

const metOfficeBulletinUrl = 'https://www.antiguamet.com/Daily_FCast.html';

/// Read the national forecast itself. Fetch time never replaces issue/expiry.
OfficialWeatherReport parseMetOfficeBulletin(String html, DateTime checkedAt) {
  if (utf8.encode(html).length > 512 * 1024) {
    throw const FormatException('Official bulletin exceeds size limit');
  }
  var text = html.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')
      .replaceAll(RegExp(r'<(script|style)\b[^>]*>.*?</\1\s*>',
          caseSensitive: false, dotAll: true), ' ')
      .replaceAll(RegExp(r'<[^>]*>'), ' ');
  text = text.replaceAllMapped(RegExp(r'&(#x[0-9a-f]+|#\d+|nbsp|amp|deg|quot|apos|lt|gt);',
      caseSensitive: false), (match) {
    final value = match[1]!.toLowerCase();
    if (value.startsWith('#')) {
      final number = value.startsWith('#x') ? int.tryParse(value.substring(2), radix: 16)
          : int.tryParse(value.substring(1));
      return number != null && number > 0 && number <= 0x10ffff
          ? String.fromCharCode(number) : ' ';
    }
    return const {'nbsp': ' ', 'amp': '&', 'deg': '°', 'quot': '"',
      'apos': "'", 'lt': '<', 'gt': '>'}[value]!;
  }).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (!RegExp(r'Antigua\s*(?:&|and)\s*Barbuda\s+National\s+Forecast',
      caseSensitive: false).hasMatch(text)) {
    throw const FormatException('Official country forecast heading missing');
  }
  final issued = RegExp(r'Forecast issued at\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)\s*,?\s*'
      r'(AST|BOT|UTC|GMT)?\s*on\s*(\d{1,2})/(\d{1,2})/(20\d{2})',
      caseSensitive: false).firstMatch(text);
  final valid = RegExp(r'Valid up to\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)\s+'
      r'(?:(?:today|tomorrow)\s+)?(?:(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\s+)?'
      r'(\d{1,2})(?:st|nd|rd|th)?\s+([a-z]+)\s+(20\d{2})',
      caseSensitive: false).firstMatch(text);
  if (issued == null || valid == null) throw const FormatException('Official forecast times missing');
  int hour(RegExpMatch m) {
    final h = int.parse(m[1]!), minute = int.parse(m[2] ?? '0');
    if (h < 1 || h > 12 || minute > 59) throw const FormatException('Invalid source time');
    return h % 12 + (m[3]!.toLowerCase() == 'pm' ? 12 : 0);
  }
  DateTime date(int year, int month, int day, int h, int minute, bool local) {
    final value = DateTime.utc(year, month, day, h, minute);
    if (value.year != year || value.month != month || value.day != day) {
      throw const FormatException('Invalid source date');
    }
    return local ? value.add(const Duration(hours: 4)) : value;
  }
  final issuedAt = date(int.parse(issued[7]!), int.parse(issued[6]!), int.parse(issued[5]!),
      hour(issued), int.parse(issued[2] ?? '0'), !const ['UTC', 'GMT'].contains(issued[4]?.toUpperCase()));
  const months = ['january','february','march','april','may','june','july','august',
    'september','october','november','december'];
  final month = months.indexOf(valid[5]!.toLowerCase()) + 1;
  if (month == 0) throw const FormatException('Invalid source month');
  final validUntil = date(int.parse(valid[6]!), month, int.parse(valid[4]!),
      hour(valid), int.parse(valid[2] ?? '0'), true);
  String section(String heading) {
    final match = RegExp('\\b$heading\\s*:\\s*(.*?)'
        r'(?=\b(?:Weather\s+(?:today|tonight|tomorrow)|Winds|Seas|Rainfall[^:]{0,80}|'
        r'Sunrise\s+tomorrow|Sunset\s+(?:today|tomorrow))\s*:|Forecast issued at|$)',
        caseSensitive: false).firstMatch(text);
    return (match?[1] ?? '').trim();
  }
  final synopsis = section('Synopsis');
  if (synopsis.isEmpty || synopsis.length > 3000) throw const FormatException('Synopsis missing');
  double temperature(String label) {
    final m = RegExp('\\b$label\\s+(-?\\d+(?:\\.\\d+)?)\\s*(?:o|°)?\\s*C\\b',
        caseSensitive: false).firstMatch(text);
    if (m == null) throw const FormatException('Official temperature missing');
    final value = double.parse(m[1]!);
    if (value < -20 || value > 60) throw const FormatException('Official temperature invalid');
    return value;
  }
  final seas = section('Seas');
  final notice = seas.split(RegExp(r'(?<=[.!?])\s+')).where((s) =>
      RegExp(r'\bsmall\s+craft\b', caseSensitive: false).hasMatch(s)).join(' ');
  final report = OfficialWeatherReport.fromJson({
    'country_code': 'AG', 'source_url': metOfficeBulletinUrl, 'status': 'ready',
    'stale': false, 'is_current': true, 'checked_at': checkedAt.toUtc().toIso8601String(),
    'fetched_at': checkedAt.toUtc().toIso8601String(), 'direct_source': true,
    'forecast': {'issued_at': issuedAt.toIso8601String(), 'valid_until': validUntil.toIso8601String(),
      'synopsis': plainWeatherSynopsis(synopsis), 'source_synopsis': synopsis,
      'synopsis_style': 'plain_language', 'high_c': temperature('High'), 'low_c': temperature('Low'),
      'marine_notice': notice, 'seas': seas, 'winds': section('Winds'),
      'weather_today': section(r'Weather\s+today'), 'weather_tonight': section(r'Weather\s+tonight')},
  });
  if (!report.isValidAt(checkedAt)) throw const FormatException('Official bulletin outside validity');
  return report;
}

/// National marine declarations supplement other official alert products.
/// Their absence alone never establishes a complete "No alerts" check.
Map<String, dynamic> mergeNationalMarineAlerts(OfficialWeatherReport report,
    Map<String, dynamic> other) {
  final checks = Map<String, dynamic>.from(other['checked'] is Map ? other['checked'] as Map : {});
  final previous = checks['bulletin:marine'];
  final previousIssue = previous is Map ? DateTime.tryParse(previous['issued']?.toString() ?? '') : null;
  if (previousIssue != null && previousIssue.isAfter(report.issuedAt)) return other;
  final names = <String>[];
  for (final type in ['Advisory', 'Warning']) {
    final declared = report.marineNotice.split(RegExp(r'(?<=[.!?])\s+')).any((sentence) =>
      !RegExp(r'\b(?:no|not|without|cancelled|canceled|discontinued|lifted)\b',
          caseSensitive: false).hasMatch(sentence) &&
      RegExp('\\bsmall\\s+craft\\s+$type\\s+(?:remains?|is|continues?)\\s+'
        r'(?:in\s+(?:effect|force)|active)\b', caseSensitive: false).hasMatch(sentence));
    if (declared) {
      names.add('Small Craft $type');
    }
  }
  final sources = Map<String, dynamic>.from(other['alert_sources'] is Map ? other['alert_sources'] as Map : {});
  final oldNational = previous is Map && previous['alerts'] is List ? previous['alerts'] as List : [];
  final combined = <String>{
    ...((other['alerts'] is List ? other['alerts'] as List : []).whereType<String>().where((name) =>
      sources[name] != 'bulletin:marine' && !(sources[name] == null && oldNational.contains(name)))),
    ...checks.entries.where((entry) => entry.key != 'bulletin:marine' && entry.value is Map &&
      (entry.value as Map)['state'] == 'active' && (entry.value as Map)['cached'] != true)
      .expand((entry) => ((entry.value as Map)['alerts'] is List
          ? (entry.value as Map)['alerts'] as List : []).whereType<String>()), ...names};
  final stamp = report.checkedAt!.toIso8601String();
  checks['bulletin:marine'] = {'state': names.isEmpty ? 'inactive' : 'active',
    'active': names.isNotEmpty, 'alerts': names, 'url': metOfficeBulletinUrl,
    'issued': report.issuedAt.toIso8601String(), 'fresh_until': report.validUntil.toIso8601String(),
    'bulletin_valid_until': report.validUntil.toIso8601String(), 'checked_at': stamp,
    'reason': 'national_marine_declaration'};
  final links = Map<String, dynamic>.from(other['links'] is Map ? other['links'] as Map : {});
  for (final name in names) {sources[name] = 'bulletin:marine'; links[name] = metOfficeBulletinUrl;}
  final otherStamp = DateTime.tryParse(other['checked_at']?.toString() ?? '');
  final verified = checks.values.where((v) => v is Map && v['state'] != 'unknown' && v['cached'] != true).length;
  return {...other, 'country_code': 'AG', 'alerts': combined.toList(),
    'links': links, 'alert_sources': sources, 'checked': checks,
    'status': other['status'] == 'ready' && other['checked'] is Map &&
        (other['checked'] as Map).isNotEmpty ? 'ready' : 'partial',
    'checked_at': otherStamp != null && otherStamp.isAfter(report.checkedAt!)
        ? other['checked_at'] : stamp,
    'coverage': {'sources_total': checks.length, 'sources_verified': verified,
      'sources_unknown': checks.length - verified},
  };
}
