import 'dart:convert';

/// Original Met Office clocks survive cache restores and failed refreshes.
class OfficialWeatherReport {
  OfficialWeatherReport._(this.json, this.forecast, this.issuedAt,
      this.validUntil, this.fetchedAt, this.checkedAt);

  factory OfficialWeatherReport.fromJson(Map<String, dynamic> json) {
    final source = Uri.tryParse(json['source_url']?.toString() ?? '');
    final raw = json['forecast'];
    if (source == null ||
        source.scheme != 'https' ||
        !const ['antiguamet.com', 'www.antiguamet.com'].contains(source.host) ||
        raw is! Map<String, dynamic>) {
      throw const FormatException(
          'Missing official weather source or forecast');
    }
    final issued =
        DateTime.tryParse(raw['issued_at']?.toString() ?? '')?.toUtc();
    final valid =
        DateTime.tryParse(raw['valid_until']?.toString() ?? '')?.toUtc();
    if (issued == null ||
        valid == null ||
        !valid.isAfter(issued) ||
        valid.difference(issued) > const Duration(hours: 48) ||
        raw['synopsis'] is! String ||
        (raw['synopsis'] as String).trim().isEmpty) {
      throw const FormatException('Invalid official weather validity');
    }
    for (final key in ['high_c', 'low_c']) {
      final value = raw[key];
      if (value is! num || !value.isFinite || value < -50 || value > 60) {
        throw const FormatException('Invalid official weather temperature');
      }
    }
    DateTime? clock(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '')?.toUtc();
    return OfficialWeatherReport._(
        Map.unmodifiable(json),
        Map.unmodifiable(raw),
        issued,
        valid,
        clock('fetched_at'),
        clock('checked_at'));
  }

  final Map<String, dynamic> json;
  final Map<String, dynamic> forecast;
  final DateTime issuedAt;
  final DateTime validUntil;
  final DateTime? fetchedAt;
  final DateTime? checkedAt;
  String get synopsis => (forecast['synopsis'] as String).trim();
  String get marineNotice => forecast['marine_notice'] is String
      ? (forecast['marine_notice'] as String).trim()
      : '';
  int get highC => (forecast['high_c'] as num).round();
  int get lowC => (forecast['low_c'] as num).round();
  bool get serverSaved => json['stale'] == true;

  bool isValidAt(DateTime now) =>
      !now.toUtc().isBefore(issuedAt) && now.toUtc().isBefore(validUntil);

  String encode() => jsonEncode(json);
}
