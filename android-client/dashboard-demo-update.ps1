# SeaPoint weather and demo update. Windows PowerShell 5.1 compatible.
# Includes new code and hashes only; no original private source is included.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$definitionJson = @'
[
  {
    "path": "lib/main.dart",
    "backup_name": "main.dart",
    "before_sha256": "07c441cd098d7008143cab0928dc1d62a5d4edbf57b8c83e8376a168e84eb3aa",
    "after_sha256": "687fea30e3bae0b7159fc898d794d13f67ff83c6e865b004ef842f478550eac2",
    "patches": [
      {
        "start": 494,
        "length": 0,
        "replacement": "import 'official_weather_feed.dart';\nimport 'weather_freshness.dart';\nimport 'uv_banner_colors.dart';\n"
      },
      {
        "start": 2557,
        "length": 38,
        "replacement": "  const MarineDashboard({super.key, this.weatherClient});\n  final http.Client? weatherClient;\n"
      },
      {
        "start": 7145,
        "length": 80,
        "replacement": "  OfficialWeatherReport? _officialWeatherReport;\n  bool _officialWeatherSaved = false;\n"
      },
      {
        "start": 7308,
        "length": 36,
        "replacement": "  late final http.Client _httpClient = widget.weatherClient ?? http.Client();\n  DateTime? _weatherSourceTime;\n  DateTime? _marineSourceTime;\n  bool _weatherSaved = false;\n  bool _marineSaved = false;\n  bool _weatherFailed = false;\n  bool _marineFailed = false;\n  bool _weatherLoading = false;\n  bool _marineLoading = false;\n"
      },
      {
        "start": 9537,
        "length": 75,
        "replacement": "  static const Duration _officialTemperatureInterval = Duration(minutes: 15);\n"
      },
      {
        "start": 10076,
        "length": 54,
        "replacement": ""
      },
      {
        "start": 10362,
        "length": 32,
        "replacement": "      Duration every, {\n      Duration retry = _retryInterval,\n      }) {\n"
      },
      {
        "start": 10454,
        "length": 0,
        "replacement": "        !checked.isAfter(now) &&\n"
      },
      {
        "start": 10524,
        "length": 85,
        "replacement": "    return attempted == null || attempted.isAfter(now) ||\n        now.difference(attempted) >= retry;\n"
      },
      {
        "start": 11698,
        "length": 0,
        "replacement": "      _restoreCachedOfficialWeather(),\n"
      },
      {
        "start": 12064,
        "length": 0,
        "replacement": "    if (widget.weatherClient == null) _httpClient.close();\n"
      },
      {
        "start": 13505,
        "length": 26,
        "replacement": "          _officialAlertsAreCached ? null : _alertsChecked,\n"
      },
      {
        "start": 13589,
        "length": 0,
        "replacement": "          retry: const Duration(minutes: 1),\n"
      },
      {
        "start": 13917,
        "length": 32,
        "replacement": "          _officialWeatherReport?.isValidAt(now) == true && !_officialWeatherSaved\n              ? _temperaturesChecked : null,\n"
      },
      {
        "start": 14025,
        "length": 0,
        "replacement": "          retry: const Duration(minutes: 1),\n"
      },
      {
        "start": 17911,
        "length": 0,
        "replacement": "          saved: true,\n"
      },
      {
        "start": 18055,
        "length": 0,
        "replacement": "          saved: true,\n"
      },
      {
        "start": 18150,
        "length": 86,
        "replacement": "  Future<void> _restoreCachedOfficialData() async {\n"
      },
      {
        "start": 18267,
        "length": 1,
        "replacement": ""
      },
      {
        "start": 18337,
        "length": 1,
        "replacement": ""
      },
      {
        "start": 18390,
        "length": 1192,
        "replacement": ""
      },
      {
        "start": 24750,
        "length": 35,
        "replacement": "      DateTime? checked, {\n      bool saved = false,\n      }) {\n"
      },
      {
        "start": 27284,
        "length": 0,
        "replacement": "      _weatherSourceTime = forecastValidTime(data);\n      _weatherSaved = saved;\n      _weatherFailed = false;\n"
      },
      {
        "start": 27378,
        "length": 35,
        "replacement": "      DateTime? checked, {\n      bool saved = false,\n      }) {\n"
      },
      {
        "start": 28723,
        "length": 0,
        "replacement": "      _marineSourceTime = forecastValidTime(data);\n      _marineSaved = saved;\n      _marineFailed = false;\n"
      },
      {
        "start": 32844,
        "length": 735,
        "replacement": ""
      },
      {
        "start": 37103,
        "length": 765,
        "replacement": "  Future<void> _restoreCachedOfficialWeather() async {\n    try {\n      final prefs = await SharedPreferences.getInstance();\n      final raw = prefs.getString('seapoint_official_weather_v1');\n      if (raw == null) return;\n      final report = OfficialWeatherReport.fromJson(\n          jsonDecode(raw) as Map<String, dynamic>);\n      if (!mounted) return;\n      setState(() {\n        _officialWeatherReport = report;\n        _officialWeatherSaved = true;\n        _officialOutlook = report.synopsis;\n        _officialBulletinChecked = report.checkedAt;\n        officialHighTempC = report.highC;\n        officialLowTempC = report.lowC;\n      });\n    } catch (e) {\n      debugPrint('Official weather cache: $e');\n"
      },
      {
        "start": 37874,
        "length": 726,
        "replacement": ""
      },
      {
        "start": 38666,
        "length": 55,
        "replacement": "      OfficialWeatherReport? report;\n      for (var attempt = 0; attempt < 5; attempt++) {\n        final response = await _httpClient\n            .get(Uri.parse('$_backendBaseUrl/official-weather'))\n            .timeout(const Duration(seconds: 12));\n        if (!mounted) return;\n        if (response.statusCode == 202) {\n          if (attempt < 4) {\n            await Future<void>.delayed(const Duration(seconds: 2));\n          }\n          continue;\n        }\n        if (response.statusCode != 200 && response.statusCode != 503) {\n          throw StateError('Official weather HTTP ${response.statusCode}');\n        }\n        report = OfficialWeatherReport.fromJson(\n            jsonDecode(response.body) as Map<String, dynamic>);\n        if (!report.isValidAt(DateTime.now()) ||\n            (_officialWeatherReport != null &&\n                report.issuedAt.isBefore(_officialWeatherReport!.issuedAt))) {\n          throw const FormatException('Official bulletin is out of date');\n        }\n        break;\n      }\n      if (report == null) throw StateError('Official bulletin still updating');\n"
      },
      {
        "start": 38749,
        "length": 27,
        "replacement": "      setState(() {\n        _officialWeatherReport = report;\n        _officialWeatherSaved = report!.serverSaved;\n        _officialBulletinUnavailable = report.serverSaved;\n        _officialOutlook = report.synopsis;\n        _officialBulletinChecked = report.checkedAt;\n        _temperaturesChecked = report.checkedAt;\n        officialHighTempC = report.highC;\n        officialLowTempC = report.lowC;\n      });\n      final prefs = await SharedPreferences.getInstance();\n      await prefs.setString('seapoint_official_weather_v1', report.encode());\n    } catch (e) {\n      if (mounted) {\n"
      },
      {
        "start": 38845,
        "length": 0,
        "replacement": "          _officialWeatherSaved = _officialWeatherReport != null;\n"
      },
      {
        "start": 38857,
        "length": 17,
        "replacement": ""
      },
      {
        "start": 38882,
        "length": 2577,
        "replacement": "      debugPrint('Official weather refresh: $e (saved data retained)');\n"
      },
      {
        "start": 42422,
        "length": 52,
        "replacement": "          ?? 'Checking alerts\u2026';\n"
      },
      {
        "start": 42492,
        "length": 34,
        "replacement": "      final response = await _httpClient\n"
      },
      {
        "start": 42579,
        "length": 49,
        "replacement": "          .timeout(const Duration(seconds: 12));\n"
      },
      {
        "start": 47403,
        "length": 0,
        "replacement": "    if (mounted) setState(() => _weatherLoading = true);\n"
      },
      {
        "start": 48426,
        "length": 34,
        "replacement": "      final response = await _httpClient\n"
      },
      {
        "start": 48865,
        "length": 16,
        "replacement": "        throw const FormatException('Missing forecast data');\n"
      },
      {
        "start": 49076,
        "length": 0,
        "replacement": "      if (mounted && key == _locationKey) {\n        setState(() => _weatherFailed = true);\n      }\n"
      },
      {
        "start": 49178,
        "length": 0,
        "replacement": "    } finally {\n      if (mounted && key == _locationKey) {\n        setState(() => _weatherLoading = false);\n      }\n"
      },
      {
        "start": 49267,
        "length": 0,
        "replacement": "    if (mounted) setState(() => _marineLoading = true);\n"
      },
      {
        "start": 49984,
        "length": 34,
        "replacement": "      final response = await _httpClient\n"
      },
      {
        "start": 50422,
        "length": 16,
        "replacement": "        throw const FormatException('Missing forecast data');\n"
      },
      {
        "start": 50599,
        "length": 0,
        "replacement": "      if (mounted && key == _locationKey) {\n        setState(() => _marineFailed = true);\n      }\n"
      },
      {
        "start": 50700,
        "length": 0,
        "replacement": "    } finally {\n      if (mounted && key == _locationKey) {\n        setState(() => _marineLoading = false);\n      }\n"
      },
      {
        "start": 51257,
        "length": 0,
        "replacement": "      _weatherSourceTime = null;\n      _marineSourceTime = null;\n      _weatherSaved = _marineSaved = false;\n      _weatherFailed = _marineFailed = false;\n"
      },
      {
        "start": 52291,
        "length": 71,
        "replacement": "      _restoreCachedOfficialData(),\n"
      },
      {
        "start": 71923,
        "length": 53,
        "replacement": "        _officialWeatherReport?.isValidAt(DateTime.now()) == true &&\n"
      },
      {
        "start": 73005,
        "length": 0,
        "replacement": "\n    final uvColors = uvBannerColorsForLabel(_uvRisk(_hourUvIndex));\n    final official = _officialWeatherReport;\n    final officialCurrent = official?.isValidAt(DateTime.now()) == true;\n    final bulletinStatus = official == null\n        ? (_officialBulletinUnavailable ? 'Bulletin unavailable' : 'Updating bulletin\u2026')\n        : '${officialCurrent ? (_officialWeatherSaved ? 'Saved bulletin' : 'Issued') : 'Out-of-date bulletin'} '\n            '${weatherClock(official.issuedAt)}';\n"
      },
      {
        "start": 74403,
        "length": 44,
        "replacement": "                const SizedBox(height: 6),\n                WeatherFreshnessBanner(\n                  now: DateTime.now(),\n                  weather: WeatherDataStatus(name: 'Weather', checkedAt: _weatherChecked,\n                    validAt: _weatherSourceTime, saved: _weatherSaved,\n                    failed: _weatherFailed, loading: _weatherLoading),\n                  marine: WeatherDataStatus(name: 'Marine', checkedAt: _marineChecked,\n                    validAt: _marineSourceTime, saved: _marineSaved,\n                    failed: _marineFailed, loading: _marineLoading),\n                ),\n                const SizedBox(height: 6),\n"
      },
      {
        "start": 74608,
        "length": 0,
        "replacement": "                  bulletinStatus: bulletinStatus,\n                  marineNotice: officialCurrent ? official?.marineNotice ?? '' : '', \n"
      },
      {
        "start": 74869,
        "length": 54,
        "replacement": "                      : officialCurrent\n"
      },
      {
        "start": 74993,
        "length": 98,
        "replacement": "                          : 'Saved synopsis: ${officialWeatherSynopsis(_officialOutlook)}',\n"
      },
      {
        "start": 75475,
        "length": 85,
        "replacement": "                      'Synopsis issued: ${weatherClock(official?.issuedAt)}\\n'\n                      'Valid until: ${weatherClock(official?.validUntil)}\\n'\n"
      },
      {
        "start": 75640,
        "length": 113,
        "replacement": "                      '${officialCurrent ? 'Current official synopsis' : 'Bulletin is not current'}\\n'\n"
      },
      {
        "start": 79417,
        "length": 46,
        "replacement": "                          backgroundColor: uvColors.background,\n                          side: BorderSide(color: uvColors.background),\n                          avatar: Icon(\n"
      },
      {
        "start": 79554,
        "length": 0,
        "replacement": "                            color: uvColors.foreground,\n"
      },
      {
        "start": 79749,
        "length": 52,
        "replacement": "                            style: TextStyle(\n                              color: uvColors.foreground,\n"
      },
      {
        "start": 109473,
        "length": 1,
        "replacement": "}\n"
      }
    ]
  },
  {
    "path": "lib/navigation_screen.dart",
    "backup_name": "navigation_screen.dart",
    "before_sha256": "c6392d22a3e72e829edf547a7c32fece258daf19352e8f407ad3bdd1e423c667",
    "after_sha256": "7c3e0f2efd91642b9a54de8969cb1e2f1fd55af4d57b66559bfd532baa3e7704",
    "patches": [
      {
        "start": 736,
        "length": 0,
        "replacement": "import 'navigation_demo_screen.dart';\n"
      },
      {
        "start": 63706,
        "length": 0,
        "replacement": "                    if (!_trackingTrip)\n                      Padding(\n                        padding: const EdgeInsets.only(top: 8),\n                        child: FilledButton.tonalIcon(\n                          onPressed: () => Navigator.of(context).push<void>(\n                            MaterialPageRoute(builder: (_) => const NavigationDemoScreen())),\n                          icon: const Icon(Icons.play_circle_outline, size: 18),\n                          label: const Text('Try demo'),\n                        ),\n                      ),\n"
      }
    ]
  },
  {
    "path": "lib/official_weather_card.dart",
    "backup_name": "official_weather_card.dart",
    "before_sha256": "8cbaf52f4f04102a63acb45462a0018ffffacee9b2a13588931159a264df7724",
    "after_sha256": "d8f73b3730911f0ed08f8ba4744332388bad462ea107ce726c19827b7a6c4c3b",
    "patches": [
      {
        "start": 466,
        "length": 0,
        "replacement": "    this.bulletinStatus = '',\n    this.marineNotice = '',\n"
      },
      {
        "start": 630,
        "length": 0,
        "replacement": "  final String bulletinStatus;\n  final String marineNotice;\n"
      },
      {
        "start": 2682,
        "length": 0,
        "replacement": "              if (marineNotice.isNotEmpty) ...[\n                Text('Marine: $marineNotice',\n                    style: const TextStyle(fontSize: 12, height: 1.3)),\n                const SizedBox(height: 5),\n              ],\n"
      },
      {
        "start": 3217,
        "length": 0,
        "replacement": "              if (bulletinStatus.isNotEmpty) ...[\n                const SizedBox(height: 6),\n                Text(bulletinStatus,\n                    style: const TextStyle(fontSize: 10, color: Color(0xFF52707C))),\n              ],\n"
      }
    ]
  },
  {
    "path": "lib/official_alert_feed.dart",
    "backup_name": "official_alert_feed.dart",
    "before_sha256": "1d84c8cdb63fd0f21f540124e2fa8f3a73cc4f412b280c8054a5befc957bf168",
    "after_sha256": "3956b7edbe5905053de85a2cb873bf3c7a8ccef8a0a30559d2b45934cef88f91",
    "patches": [
      {
        "start": 10181,
        "length": 133,
        "replacement": "      return alerts.isEmpty ? 'Checking alerts\u2026' : '$names \u00b7 Checking for updates';\n"
      },
      {
        "start": 10338,
        "length": 151,
        "replacement": "      return alerts.isEmpty ? 'Alerts not updated' : '$names \u00b7 Saved report';\n"
      },
      {
        "start": 10561,
        "length": 213,
        "replacement": "    final retained = sourceMetadata['retained_alerts'];\n    final saved = _map('checked').values.any(\n        (source) => source is Map && source['cached'] == true);\n    if (saved || retained is List && retained.isNotEmpty) {\n      return alerts.isEmpty ? 'Alerts not updated' : '$names \u00b7 Includes saved alerts';\n"
      },
      {
        "start": 10780,
        "length": 1161,
        "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No alerts' : names;\n    if (alerts.isNotEmpty) return '$names \u00b7 Further updates unavailable';\n    return effectiveStatus == 'partial'\n        ? 'Unable to confirm alerts'\n        : 'Alerts unavailable';\n"
      },
      {
        "start": 12394,
        "length": 206,
        "replacement": ""
      }
    ]
  },
  {
    "path": "lib/official_weather_feed.dart",
    "backup_name": "official_weather_feed.dart",
    "content": "import 'dart:convert';\n\n/// Original Met Office clocks survive cache restores and failed refreshes.\nclass OfficialWeatherReport {\n  OfficialWeatherReport._(this.json, this.forecast, this.issuedAt,\n      this.validUntil, this.fetchedAt, this.checkedAt);\n\n  factory OfficialWeatherReport.fromJson(Map<String, dynamic> json) {\n    final source = Uri.tryParse(json['source_url']?.toString() ?? '');\n    final raw = json['forecast'];\n    if (source == null ||\n        source.scheme != 'https' ||\n        !const ['antiguamet.com', 'www.antiguamet.com'].contains(source.host) ||\n        raw is! Map<String, dynamic>) {\n      throw const FormatException(\n          'Missing official weather source or forecast');\n    }\n    final issued =\n        DateTime.tryParse(raw['issued_at']?.toString() ?? '')?.toUtc();\n    final valid =\n        DateTime.tryParse(raw['valid_until']?.toString() ?? '')?.toUtc();\n    if (issued == null ||\n        valid == null ||\n        !valid.isAfter(issued) ||\n        valid.difference(issued) > const Duration(hours: 48) ||\n        raw['synopsis'] is! String ||\n        (raw['synopsis'] as String).trim().isEmpty) {\n      throw const FormatException('Invalid official weather validity');\n    }\n    for (final key in ['high_c', 'low_c']) {\n      final value = raw[key];\n      if (value is! num || !value.isFinite || value < -50 || value > 60) {\n        throw const FormatException('Invalid official weather temperature');\n      }\n    }\n    DateTime? clock(String key) =>\n        DateTime.tryParse(json[key]?.toString() ?? '')?.toUtc();\n    return OfficialWeatherReport._(\n        Map.unmodifiable(json),\n        Map.unmodifiable(raw),\n        issued,\n        valid,\n        clock('fetched_at'),\n        clock('checked_at'));\n  }\n\n  final Map<String, dynamic> json;\n  final Map<String, dynamic> forecast;\n  final DateTime issuedAt;\n  final DateTime validUntil;\n  final DateTime? fetchedAt;\n  final DateTime? checkedAt;\n  String get synopsis => (forecast['synopsis'] as String).trim();\n  String get marineNotice => forecast['marine_notice'] is String\n      ? (forecast['marine_notice'] as String).trim()\n      : '';\n  int get highC => (forecast['high_c'] as num).round();\n  int get lowC => (forecast['low_c'] as num).round();\n  bool get serverSaved => json['stale'] == true;\n\n  bool isValidAt(DateTime now) =>\n      !now.toUtc().isBefore(issuedAt) && now.toUtc().isBefore(validUntil);\n\n  String encode() => jsonEncode(json);\n}\n",
    "sha256": "bc2d7f53e02be18c1c9b0760124861e6acb45d15876f4c256715ec6a44f24516"
  },
  {
    "path": "lib/weather_freshness.dart",
    "backup_name": "weather_freshness.dart",
    "content": "import 'package:flutter/material.dart';\n\n/// Open-Meteo's unzoned times use its declared UTC offset, not phone time.\nDateTime? forecastValidTime(Map<String, dynamic> data) {\n  final current = data['current'];\n  if (current is! Map || current['time'] is! String) return null;\n  final text = current['time'] as String;\n  final parsed = DateTime.tryParse(text);\n  if (parsed == null) return null;\n  if (RegExp(r'(Z|[+-]\\d\\d:\\d\\d)$').hasMatch(text)) return parsed.toUtc();\n  final offset = data['utc_offset_seconds'];\n  if (offset is! num || !offset.isFinite || offset.abs() > 14 * 3600) {\n    return null;\n  }\n  return DateTime.utc(parsed.year, parsed.month, parsed.day, parsed.hour,\n          parsed.minute, parsed.second)\n      .subtract(Duration(seconds: offset.toInt()));\n}\n\nString weatherClock(DateTime? value) {\n  if (value == null) return 'time unavailable';\n  final local = value.toUtc().subtract(const Duration(hours: 4));\n  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;\n  return '$hour:${local.minute.toString().padLeft(2, '0')} '\n      '${local.hour < 12 ? 'AM' : 'PM'} \u00b7 ${local.day}/${local.month}';\n}\n\nclass WeatherDataStatus {\n  const WeatherDataStatus(\n      {required this.name,\n      this.checkedAt,\n      this.validAt,\n      this.saved = false,\n      this.failed = false,\n      this.loading = false});\n  final String name;\n  final DateTime? checkedAt;\n  final DateTime? validAt;\n  final bool saved;\n  final bool failed;\n  final bool loading;\n\n  bool isOldAt(DateTime now) =>\n      checkedAt == null ||\n      validAt == null ||\n      now.difference(checkedAt!) > const Duration(hours: 2) ||\n      now.difference(validAt!) > const Duration(hours: 2) ||\n      validAt!.difference(now) > const Duration(minutes: 30) ||\n      checkedAt!.difference(now) > const Duration(minutes: 2);\n\n  String textAt(DateTime now) {\n    if (checkedAt == null) {\n      return '$name \u00b7 ${loading ? 'Updating\u2026' : 'Unavailable \u2014 pull down to retry'}';\n    }\n    final status = isOldAt(now)\n        ? 'Out of date'\n        : failed || saved\n            ? 'Saved forecast'\n            : 'Updated';\n    return '$name \u00b7 $status ${weatherClock(checkedAt)}${loading ? ' \u00b7 Updating\u2026' : failed ? ' \u00b7 Update unavailable' : ''}';\n  }\n}\n\nclass WeatherFreshnessBanner extends StatelessWidget {\n  const WeatherFreshnessBanner(\n      {super.key,\n      required this.weather,\n      required this.marine,\n      required this.now});\n  final WeatherDataStatus weather;\n  final WeatherDataStatus marine;\n  final DateTime now;\n\n  @override\n  Widget build(BuildContext context) => Padding(\n        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),\n        child: Tooltip(\n          message: 'Open-Meteo forecast data. All times are Antigua time.\\n'\n              'Weather valid for: ${weatherClock(weather.validAt)}\\n'\n              'Marine valid for: ${weatherClock(marine.validAt)}\\n'\n              'Saved forecasts keep their original update times.',\n          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [\n            const Padding(\n                padding: EdgeInsets.only(top: 2, right: 6),\n                child: Icon(Icons.update, size: 15, color: Color(0xFF52707C))),\n            Expanded(\n                child: Column(\n                    crossAxisAlignment: CrossAxisAlignment.start,\n                    children: [\n                  for (final source in [weather, marine])\n                    Text(source.textAt(now),\n                        style: TextStyle(\n                            fontSize: 11,\n                            height: 1.4,\n                            color: source.failed ||\n                                    source.checkedAt != null &&\n                                        source.isOldAt(now)\n                                ? const Color(0xFF935100)\n                                : const Color(0xFF52707C))),\n                ])),\n          ]),\n        ),\n      );\n}\n",
    "sha256": "e9e009e05d13bbccdd4a0ebe9c63db779b5f45b08dc45f8269f2f8f459d2ba34"
  },
  {
    "path": "lib/uv_banner_colors.dart",
    "backup_name": "uv_banner_colors.dart",
    "content": "import 'package:flutter/material.dart';\n\n/// Colors only: the caller keeps its existing UV number, label and wording.\nclass UvBannerColors {\n  const UvBannerColors(this.background, this.foreground);\n  final Color background;\n  final Color foreground;\n}\n\nUvBannerColors uvBannerColorsForLabel(String existingLabel) {\n  final key = existingLabel.toLowerCase().replaceAll(RegExp(r'[\\s_-]+'), '');\n  return switch (key) {\n    'low' => const UvBannerColors(Color(0xFF2E7D32), Colors.white),\n    'moderate' => const UvBannerColors(Color(0xFFFFEB3B), Color(0xFF172027)),\n    'high' => const UvBannerColors(Color(0xFFFB8C00), Color(0xFF172027)),\n    'veryhigh' => const UvBannerColors(Color(0xFFC62828), Colors.white),\n    'extreme' => const UvBannerColors(Color(0xFF7B1FA2), Colors.white),\n    _ => const UvBannerColors(Color(0xFF546E7A), Colors.white),\n  };\n}\n",
    "sha256": "c2a054a8cc569f333a32eb490229929a9ec1fb0429163a8c337b2416937c1ba7"
  },
  {
    "path": "lib/navigation_demo_controller.dart",
    "backup_name": "navigation_demo_controller.dart",
    "content": "import 'package:flutter/foundation.dart';\nimport 'package:maplibre_gl/maplibre_gl.dart';\nimport 'live_guidance.dart';\n\n/// Synthetic offshore positions only. This controller has no GPS, trip-storage,\n/// preferences or weather dependencies and cannot create a recorded real trip.\nclass NavigationDemoController extends ChangeNotifier {\n  static const route = <LatLng>[\n    LatLng(17.200, -61.900),\n    LatLng(17.205, -61.900),\n    LatLng(17.205, -61.895),\n    LatLng(17.205, -61.890),\n    LatLng(17.205, -61.885),\n  ];\n  static const simulatedSpeedKnots = 15.0;\n  LatLng position = route.first;\n  LatLng _vessel = route.first;\n  final List<List<LatLng>> _segments = [\n    [route.first]\n  ];\n  int activeLeg = 0;\n  int _cursor = 0;\n  double elapsedSeconds = 0;\n  double _lastFixAt = 0;\n  double _gapUntil = 0;\n  double _metres = 0;\n  double maximumSpeedKnots = 0;\n  bool playing = false;\n  bool finished = false;\n  bool _newSegment = false;\n\n  bool get isSimulation => true;\n  bool get gpsGap => elapsedSeconds < _gapUntil;\n  bool get hasFreshFix => elapsedSeconds - _lastFixAt <= 10;\n  double? get course => hasFreshFix && !finished\n      ? guidanceBearing(position, route[activeLeg + 1])\n      : null;\n  double get heading => _cursor >= route.length - 1\n      ? guidanceBearing(route[route.length - 2], route.last)\n      : guidanceBearing(_vessel, route[_cursor + 1]);\n  double get speedKnots =>\n      playing && !gpsGap && !finished ? simulatedSpeedKnots : 0;\n  double get distanceNm => _metres / 1852;\n  double get averageSpeedKnots =>\n      elapsedSeconds == 0 ? 0 : distanceNm * 3600 / elapsedSeconds;\n  List<List<LatLng>> get segments => _segments\n      .map((s) => List<LatLng>.unmodifiable(s))\n      .toList(growable: false);\n  List<LatLng> get guidance =>\n      course == null ? [] : [position, ...route.skip(activeLeg + 1)];\n\n  void playPause() {\n    if (finished) return;\n    playing = !playing;\n    notifyListeners();\n  }\n\n  void tick(double seconds) {\n    if (!playing ||\n        finished ||\n        !seconds.isFinite ||\n        seconds <= 0 ||\n        seconds > 60) {\n      return;\n    }\n    elapsedSeconds += seconds;\n    var remaining = simulatedSpeedKnots * 1852 / 3600 * seconds;\n    while (remaining > 0 && _cursor < route.length - 1) {\n      final target = route[_cursor + 1];\n      final distance = guidanceDistance(_vessel, target);\n      if (distance <= remaining) {\n        _vessel = target;\n        _cursor++;\n        remaining -= distance;\n      } else {\n        final t = remaining / distance;\n        _vessel = LatLng(\n            _vessel.latitude + (target.latitude - _vessel.latitude) * t,\n            _vessel.longitude + (target.longitude - _vessel.longitude) * t);\n        remaining = 0;\n      }\n    }\n    if (gpsGap) {\n      _newSegment = true;\n    } else {\n      if (_newSegment) {\n        _segments.add([_vessel]);\n        _newSegment = false;\n      } else {\n        _metres += guidanceDistance(position, _vessel);\n        _segments.last.add(_vessel);\n      }\n      position = _vessel;\n      _lastFixAt = elapsedSeconds;\n      activeLeg = guidanceLeg(position, route, activeLeg, 4);\n      maximumSpeedKnots = simulatedSpeedKnots;\n      if (_cursor == route.length - 1) {\n        finished = true;\n        playing = false;\n      }\n    }\n    notifyListeners();\n  }\n\n  void skipTurns() {\n    if (finished || gpsGap) return;\n    final a = route[route.length - 2];\n    final b = route.last;\n    _vessel =\n        LatLng((a.latitude + b.latitude) / 2, (a.longitude + b.longitude) / 2);\n    position = _vessel;\n    _cursor = route.length - 2;\n    activeLeg = guidanceLeg(position, route, activeLeg, 4);\n    _lastFixAt = elapsedSeconds;\n    // A deliberate jump is a new segment, never invented travelled distance.\n    _segments.add([position]);\n    notifyListeners();\n  }\n\n  void simulateGpsGap() {\n    if (!finished) {\n      _gapUntil = elapsedSeconds + 20;\n      notifyListeners();\n    }\n  }\n\n  void stop() {\n    playing = false;\n    finished = true;\n    notifyListeners();\n  }\n\n  void reset() {\n    position = _vessel = route.first;\n    _segments\n      ..clear()\n      ..add([route.first]);\n    activeLeg = _cursor = 0;\n    elapsedSeconds = _lastFixAt = _gapUntil = _metres = maximumSpeedKnots = 0;\n    playing = finished = _newSegment = false;\n    notifyListeners();\n  }\n}\n",
    "sha256": "db9d2c93fbdc116a79a541ea85c17b3f3e2f191757941945223fd1a551a34b4d"
  },
  {
    "path": "lib/navigation_demo_screen.dart",
    "backup_name": "navigation_demo_screen.dart",
    "content": "import 'dart:async';\nimport 'package:flutter/material.dart';\nimport 'package:maplibre_gl/maplibre_gl.dart';\nimport 'navigation_boat_marker.dart';\nimport 'navigation_demo_controller.dart';\n\n/// A separate simulator. It never starts GPS or the real trip recorder.\nclass NavigationDemoScreen extends StatefulWidget {\n  const NavigationDemoScreen({super.key});\n  @override\n  State<NavigationDemoScreen> createState() => _NavigationDemoScreenState();\n}\n\nclass _NavigationDemoScreenState extends State<NavigationDemoScreen> {\n  final _demo = NavigationDemoController();\n  MapLibreMapController? _map;\n  Timer? _timer;\n  bool _styleReady = false;\n  bool _updatingMap = false;\n  bool _mapPending = false;\n  bool _projecting = false;\n  bool _projectPending = false;\n  bool _summaryShown = false;\n  Offset? _boat;\n  double _bearing = 0;\n  double _playback = 8;\n  String? _mapNotice;\n\n  @override\n  void initState() {\n    super.initState();\n    _demo.addListener(_changed);\n    _timer = Timer.periodic(\n        const Duration(milliseconds: 100), (_) => _demo.tick(.1 * _playback));\n  }\n\n  @override\n  void dispose() {\n    _timer?.cancel();\n    _demo.removeListener(_changed);\n    _demo.dispose();\n    _map?.dispose();\n    super.dispose();\n  }\n\n  void _changed() {\n    if (!mounted) return;\n    setState(() {});\n    unawaited(_updateMap());\n    unawaited(_project());\n    if (!_demo.finished) _summaryShown = false;\n    if (_demo.finished && !_summaryShown) {\n      _summaryShown = true;\n      WidgetsBinding.instance.addPostFrameCallback((_) {\n        if (mounted) {\n          unawaited(showDialog<void>(\n              context: context,\n              builder: (_) => AlertDialog(\n                    title: const Text('Demo summary'),\n                    content: Column(mainAxisSize: MainAxisSize.min, children: [\n                      const Text('Simulated trip \u2014 no real trip was saved.'),\n                      const SizedBox(height: 16),\n                      Text(\n                          'Average speed: ${_demo.averageSpeedKnots.toStringAsFixed(1)} kt'),\n                      Text(\n                          'Maximum speed: ${_demo.maximumSpeedKnots.toStringAsFixed(1)} kt'),\n                      Text(\n                          'Distance: ${_demo.distanceNm.toStringAsFixed(2)} NM'),\n                      Text('Elapsed: ${demoElapsed(_demo.elapsedSeconds)}'),\n                    ]),\n                    actions: [\n                      TextButton(\n                          onPressed: () => Navigator.pop(context),\n                          child: const Text('Done'))\n                    ],\n                  )));\n        }\n      });\n    }\n  }\n\n  Map<String, dynamic> _feature(String type, Object coordinates) => {\n        'type': 'FeatureCollection',\n        'features': [\n          {\n            'type': 'Feature',\n            'properties': {'simulated': true},\n            'geometry': {'type': type, 'coordinates': coordinates},\n          }\n        ],\n      };\n  Map<String, dynamic> get _empty =>\n      {'type': 'FeatureCollection', 'features': []};\n  List<List<double>> _coordinates(Iterable<LatLng> points) =>\n      points.map((p) => [p.longitude, p.latitude]).toList();\n  Map<String, dynamic> _line(List<LatLng> points) =>\n      points.length < 2 ? _empty : _feature('LineString', _coordinates(points));\n\n  Future<void> _styleLoaded() async {\n    final map = _map;\n    if (map == null) return;\n    try {\n      for (final id in ['demo-plan', 'demo-track', 'demo-guidance']) {\n        await map.addGeoJsonSource(id, _empty);\n      }\n      await map.addLineLayer(\n          'demo-plan',\n          'demo-plan-line',\n          const LineLayerProperties(\n              lineColor: '#25B8FF',\n              lineWidth: 3.5,\n              lineDasharray: [\n                'literal',\n                [2.4, 1.6]\n              ],\n              lineCap: 'round',\n              lineJoin: 'round'));\n      await map.addLineLayer(\n          'demo-track',\n          'demo-track-white',\n          const LineLayerProperties(\n              lineColor: '#FFFFFF',\n              lineWidth: 4,\n              lineCap: 'round',\n              lineJoin: 'round'));\n      await map.addLineLayer(\n          'demo-track',\n          'demo-track-black',\n          const LineLayerProperties(\n              lineColor: '#000000',\n              lineWidth: 2.25,\n              lineCap: 'round',\n              lineJoin: 'round'));\n      await map.addLineLayer(\n          'demo-guidance',\n          'demo-guidance-line',\n          const LineLayerProperties(\n              lineColor: '#75E7FF',\n              lineWidth: 2.5,\n              lineCap: 'round',\n              lineJoin: 'round'));\n      if (!mounted) return;\n      _styleReady = true;\n      await _updateMap();\n      await _project();\n    } catch (_) {\n      if (mounted) {\n        setState(() =>\n            _mapNotice = 'Sample map unavailable. Demo controls still work.');\n      }\n    }\n  }\n\n  Future<void> _updateMap() async {\n    _mapPending = true;\n    if (_updatingMap || !_styleReady || _map == null) return;\n    _updatingMap = true;\n    try {\n      while (_mapPending && mounted && _styleReady) {\n        _mapPending = false;\n        final lines = _demo.segments\n            .where((s) => s.length >= 2)\n            .map(_coordinates)\n            .toList();\n        await _map!.setGeoJsonSource(\n            'demo-plan', _line(NavigationDemoController.route));\n        await _map!.setGeoJsonSource('demo-track',\n            lines.isEmpty ? _empty : _feature('MultiLineString', lines));\n        await _map!.setGeoJsonSource('demo-guidance', _line(_demo.guidance));\n      }\n    } catch (_) {/* Recreate overlays on the next style load. */} finally {\n      _updatingMap = false;\n    }\n  }\n\n  Future<void> _project() async {\n    _projectPending = true;\n    if (_projecting || !_styleReady || _map == null) return;\n    _projecting = true;\n    try {\n      while (_projectPending && mounted) {\n        _projectPending = false;\n        final point = await _map!.toScreenLocation(_demo.position);\n        if (!mounted) return;\n        final logical = logicalBoatPosition(point.x.toDouble(),\n            point.y.toDouble(), MediaQuery.devicePixelRatioOf(context),\n            android: usesAndroidMapPixels);\n        if (!_projectPending) setState(() => _boat = logical);\n      }\n    } catch (_) {\n      if (mounted) setState(() => _boat = null);\n    } finally {\n      _projecting = false;\n    }\n  }\n\n  @override\n  Widget build(BuildContext context) => Scaffold(\n        backgroundColor: const Color(0xFF08243A),\n        appBar: AppBar(title: const Text('Navigation demo')),\n        body: Column(children: [\n          const Material(\n              color: Color(0xFFFFE8A3),\n              child: Padding(\n                  padding: EdgeInsets.symmetric(vertical: 9, horizontal: 16),\n                  child: Text(\n                      'DEMO \u2022 Simulated positions \u2022 No real trip is saved',\n                      textAlign: TextAlign.center,\n                      style: TextStyle(\n                          color: Color(0xFF392900),\n                          fontWeight: FontWeight.bold)))),\n          Expanded(\n              child: Stack(children: [\n            Positioned.fill(\n                child: MapLibreMap(\n              styleString: 'https://tiles.openfreemap.org/styles/liberty',\n              initialCameraPosition: const CameraPosition(\n                  target: LatLng(17.186, -61.868), zoom: 11.8),\n              compassEnabled: false,\n              trackCameraPosition: true,\n              onMapCreated: (map) => _map = map,\n              onStyleLoadedCallback: _styleLoaded,\n              onCameraMove: (camera) {\n                _bearing = camera.bearing;\n                unawaited(_project());\n              },\n            )),\n            if (_boat != null)\n              Positioned(\n                  left: _boat!.dx - NavigationBoatMarker.size / 2,\n                  top: _boat!.dy - NavigationBoatMarker.size / 2,\n                  child: NavigationBoatMarker(\n                      heading: _demo.heading, mapBearing: _bearing)),\n            Positioned(\n                top: 12,\n                left: 12,\n                right: 12,\n                child: DemoCourseCard(controller: _demo)),\n            if (_mapNotice != null)\n              Positioned(\n                  top: 105,\n                  left: 12,\n                  right: 12,\n                  child: Material(\n                      color: Colors.amber.shade100,\n                      child: Padding(\n                          padding: const EdgeInsets.all(8),\n                          child: Text(_mapNotice!)))),\n          ])),\n          NavigationDemoControls(\n              controller: _demo,\n              playback: _playback,\n              onPlayback: () => setState(() => _playback = _playback == 4\n                  ? 8\n                  : _playback == 8\n                      ? 12\n                      : 4)),\n        ]),\n      );\n}\n\nString demoElapsed(double seconds) {\n  final total = seconds.floor();\n  return '${(total ~/ 3600).toString().padLeft(2, '0')}:'\n      '${(total ~/ 60 % 60).toString().padLeft(2, '0')}:'\n      '${(total % 60).toString().padLeft(2, '0')}';\n}\n\nclass DemoCourseCard extends StatelessWidget {\n  const DemoCourseCard({super.key, required this.controller});\n  final NavigationDemoController controller;\n  @override\n  Widget build(BuildContext context) => AnimatedBuilder(\n      animation: controller,\n      builder: (context, _) {\n        final course = controller.course;\n        return Material(\n            color: const Color(0xDD08243A),\n            borderRadius: BorderRadius.circular(16),\n            child: Padding(\n                padding: const EdgeInsets.all(12),\n                child: Column(\n                    crossAxisAlignment: CrossAxisAlignment.start,\n                    children: [\n                      Text(\n                          controller.finished\n                              ? 'Demo ended'\n                              : course == null\n                                  ? 'Waiting for simulated GPS'\n                                  : 'Course ${course.round().toString().padLeft(3, '0')}\u00b0',\n                          style: const TextStyle(\n                              color: Colors.white,\n                              fontSize: 17,\n                              fontWeight: FontWeight.bold)),\n                      Text(\n                          'Leg ${controller.activeLeg + 1} of ${NavigationDemoController.route.length - 1}',\n                          style: const TextStyle(color: Colors.white70)),\n                      if (controller.gpsGap)\n                        const Text('Simulated GPS gap',\n                            style: TextStyle(color: Colors.amber)),\n                    ])));\n      });\n}\n\nclass NavigationDemoControls extends StatelessWidget {\n  const NavigationDemoControls(\n      {super.key,\n      required this.controller,\n      required this.playback,\n      required this.onPlayback});\n  final NavigationDemoController controller;\n  final double playback;\n  final VoidCallback onPlayback;\n  @override\n  Widget build(BuildContext context) => AnimatedBuilder(\n      animation: controller,\n      builder: (context, _) => SafeArea(\n          top: false,\n          child: Material(\n              color: const Color(0xFF08243A),\n              child: Padding(\n                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),\n                  child: Column(mainAxisSize: MainAxisSize.min, children: [\n                    Wrap(\n                        spacing: 8,\n                        runSpacing: 4,\n                        alignment: WrapAlignment.center,\n                        children: [\n                          FilledButton.icon(\n                              onPressed: controller.finished\n                                  ? null\n                                  : controller.playPause,\n                              icon: Icon(controller.playing\n                                  ? Icons.pause\n                                  : Icons.play_arrow),\n                              label: Text(\n                                  controller.playing ? 'Pause' : 'Play demo')),\n                          TextButton(\n                              onPressed: onPlayback,\n                              child: Text('${playback.toInt()}\u00d7 playback')),\n                          IconButton(\n                              tooltip: 'Restart demo',\n                              onPressed: controller.reset,\n                              icon: const Icon(Icons.replay,\n                                  color: Colors.white)),\n                        ]),\n                    Wrap(\n                        spacing: 12,\n                        runSpacing: 4,\n                        alignment: WrapAlignment.center,\n                        children: [\n                          TextButton(\n                              onPressed: controller.finished\n                                  ? null\n                                  : controller.skipTurns,\n                              child: const Text('Skip turns')),\n                          TextButton(\n                              onPressed: controller.finished\n                                  ? null\n                                  : controller.simulateGpsGap,\n                              child: const Text('GPS gap')),\n                          TextButton(\n                              onPressed:\n                                  controller.finished ? null : controller.stop,\n                              child: const Text('End demo')),\n                        ]),\n                    Text(\n                        'Speed ${controller.speedKnots.toStringAsFixed(1)} kt  \u2022  Max ${controller.maximumSpeedKnots.toStringAsFixed(1)} kt',\n                        style: const TextStyle(color: Colors.white)),\n                    Text(\n                        'Average ${controller.averageSpeedKnots.toStringAsFixed(1)} kt  \u2022  ${controller.distanceNm.toStringAsFixed(2)} NM',\n                        style: const TextStyle(color: Colors.white)),\n                    Text(\n                        'Elapsed ${demoElapsed(controller.elapsedSeconds)}  \u2022  Heading ${controller.heading.round()}\u00b0 (demo)',\n                        style: const TextStyle(color: Colors.white70)),\n                  ])))));\n}\n",
    "sha256": "5b9ad1a876c86e109b7481e40bf82ab354f74cd759459fec24fba23aacf2a65e"
  }
]
'@
$parsedDefinitions = ConvertFrom-Json -InputObject $definitionJson
$definitions = @($parsedDefinitions)
if ($definitions.Count -ne 9) { throw 'Invalid update file list. No files changed.' }

function Get-SeaPointHash([byte[]]$bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}
function Get-SeaPointOriginalOffset([int]$normalizedOffset, $crlfPositions) {
    $extra = 0
    foreach ($position in $crlfPositions) {
        if ($position -ge $normalizedOffset) { break }
        $extra++
    }
    return $normalizedOffset + $extra
}
function Get-SeaPointPatchedFile([byte[]]$bytes, $definition) {
    $body = $utf8.GetString($bytes)
    $bom = ''
    while ($body.Length -gt 0 -and $body[0] -eq [char]0xFEFF) {
        $bom += [char]0xFEFF
        $body = $body.Substring(1)
    }
    $normalized = $body.Replace("`r`n", "`n").Replace("`r", "`n")
    $hash = Get-SeaPointHash ($utf8.GetBytes($normalized))
    if ($hash -eq $definition.after_sha256) { return ,$bytes }
    if ($hash -ne $definition.before_sha256) {
        throw ($definition.path + ' differs from the reviewed project. No files changed. Please send the current app ZIP.')
    }
    $previousEnd = -1
    foreach ($patch in @($definition.patches | Sort-Object start)) {
        if ($patch.start -lt 0 -or $patch.length -lt 0 -or
            $patch.start -lt $previousEnd -or $patch.start + $patch.length -gt $normalized.Length) {
            throw 'Invalid source update ranges. No files changed.'
        }
        $previousEnd = $patch.start + $patch.length
    }
    $crlfPositions = New-Object 'System.Collections.Generic.List[int]'
    foreach ($newline in [regex]::Matches($body, "`r`n")) {
        $crlfPositions.Add($newline.Index - $crlfPositions.Count)
    }
    $defaultNewLine = [regex]::Match($body, "`r`n|`n|`r").Value
    if ($defaultNewLine.Length -eq 0) { $defaultNewLine = "`n" }
    foreach ($patch in @($definition.patches | Sort-Object start -Descending)) {
        $start = Get-SeaPointOriginalOffset $patch.start $crlfPositions
        $end = Get-SeaPointOriginalOffset ($patch.start + $patch.length) $crlfPositions
        $originalBlock = $body.Substring($start, $end - $start)
        $newLine = [regex]::Match($originalBlock, "`r`n|`n|`r").Value
        if ($newLine.Length -eq 0) { $newLine = $defaultNewLine }
        $replacement = ([string]$patch.replacement).Replace("`n", $newLine)
        $body = $body.Substring(0, $start) + $replacement + $body.Substring($end)
    }
    $verified = $body.Replace("`r`n", "`n").Replace("`r", "`n")
    if ((Get-SeaPointHash ($utf8.GetBytes($verified))) -ne $definition.after_sha256) {
        throw 'Prepared source failed verification. No files changed.'
    }
    return ,($utf8.GetBytes($bom + $body))
}
$projectRoot = (Get-Location).ProviderPath
if (!(Test-Path -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') -PathType Leaf)) {
    throw 'Run this from the SeaPoint project folder in the Android Studio Terminal. No files changed.'
}
Write-Host 'Preparing SeaPoint weather and demo update. Trips and settings are retained.'

$items = @()
foreach ($definition in $definitions) {
    $path = Join-Path $projectRoot $definition.path
    $exists = Test-Path -LiteralPath $path -PathType Leaf
    if ((Test-Path -LiteralPath $path) -and !$exists) {
        throw ($definition.path + ' is not a regular file. No files changed.')
    }
    $original = [byte[]]@()
    if ($exists) { $original = [IO.File]::ReadAllBytes($path) }
    if ($null -ne $definition.PSObject.Properties['content']) {
        $payload = $utf8.GetBytes([string]$definition.content)
        if ((Get-SeaPointHash $payload) -ne $definition.sha256) {
            throw 'An embedded weather/demo update file failed verification. No files changed.'
        }
        if ($exists) {
            $oldText = $utf8.GetString($original).TrimStart([char]0xFEFF).Replace("`r`n", "`n")
            if ($oldText -ne $utf8.GetString($payload)) {
                throw ($definition.path + ' has other local changes. No files changed.')
            }
            $payload = $original
        }
    } else {
        if (!$exists) { throw ($definition.path + ' is missing. No files changed.') }
        if ($definition.path -eq 'pubspec.yaml' -and
            [regex]::IsMatch($utf8.GetString($original), '(?m)^  path_provider:')) {
            $payload = $original
        } else { $payload = Get-SeaPointPatchedFile $original $definition }
    }
    $items += [PSCustomObject]@{
        Exists = $exists
        Relative = [string]$definition.path
        Path = $path
        BackupName = [string]$definition.backup_name
        Original = $original
        OriginalHash = Get-SeaPointHash $original
        Payload = $payload
        PayloadHash = Get-SeaPointHash $payload
    }
}
if (@($items | Where-Object { $_.OriginalHash -ne $_.PayloadHash }).Count -eq 0) {
    Write-Host 'The SeaPoint weather and demo update is already installed. Stop the app and click Run in Android Studio to load it on your phone.'

    return
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw 'A SeaPoint file changed while the update was being prepared. No files changed.'
    }
}

$backupDirectory = Join-Path $projectRoot ('.seapoint-backups/dashboard-demo-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($backupDirectory)
foreach ($item in $items) {
    if (!$item.Exists) { continue }
    $backupPath = Join-Path $backupDirectory $item.BackupName
    [IO.File]::WriteAllBytes($backupPath, $item.Original)
    if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($backupPath))) -ne $item.OriginalHash) {
        throw "A weather and demo update backup did not pass verification. No project files changed. Backups: $backupDirectory"
    }
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw "A SeaPoint file changed before installation. No files changed. Backups: $backupDirectory"
    }
}

try {
    foreach ($item in $items) {
        if ($item.OriginalHash -eq $item.PayloadHash) { continue }
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($item.Path))
        # WRITE_DASHBOARD_TARGET
        [IO.File]::WriteAllBytes($item.Path, $item.Payload)
        if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.PayloadHash) {
            throw ('Installed ' + $item.Relative + ' did not pass verification.')
        }
    }
} catch {
    $installError = $_
    $restoreErrors = @()
    foreach ($item in $items) {
        try {
            if (!$item.Exists) {
                if (Test-Path -LiteralPath $item.Path -PathType Leaf) { [IO.File]::Delete($item.Path) }
                continue
            }
            [IO.File]::WriteAllBytes($item.Path, $item.Original)
            if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash) {
                throw 'Restored file did not pass verification.'
            }
        } catch { $restoreErrors += ($item.Relative + ': ' + $_.ToString()) }
    }
    if ($restoreErrors.Count -gt 0) {
        throw "Weather and demo update failed and an original file could not be restored. Restore the backups: $backupDirectory. Original error: $installError. Restore errors: $($restoreErrors -join '; ')"
    }
    throw "Weather and demo update failed; the original files were restored. Backups: $backupDirectory. Original error: $installError"
}

Write-Host 'SeaPoint weather and demo update installed.'
Write-Host ('Backups: ' + $backupDirectory)
Write-Host 'Run flutter analyze, then run SeaPoint on your connected Android phone.'

