# SeaPoint Met Office opening refresh. Windows PowerShell 5.1 compatible.
# Includes new code and hashes only; no original private source is included.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$definitionJson = @'
[
  {
    "path": "lib/main.dart",
    "backup_name": "main.dart",
    "before_sha256": "687fea30e3bae0b7159fc898d794d13f67ff83c6e865b004ef842f478550eac2",
    "after_sha256": "ab203750f244d793447e0bf6405d45febd0166d04c427a72e0fdb9010509a6c2",
    "patches": [
      {
        "start": 531,
        "length": 0,
        "replacement": "import 'official_dashboard_client.dart';\nimport 'official_weather_links.dart';\n"
      },
      {
        "start": 2515,
        "length": 0,
        "replacement": "  final String countryCode;\n"
      },
      {
        "start": 2600,
        "length": 0,
        "replacement": "      {this.countryCode = 'AG'}\n"
      },
      {
        "start": 2659,
        "length": 58,
        "replacement": "  const MarineDashboard({super.key, this.weatherClient, this.clock});\n"
      },
      {
        "start": 2753,
        "length": 0,
        "replacement": "  final DateTime Function()? clock;\n"
      },
      {
        "start": 7551,
        "length": 0,
        "replacement": "  DateTime get _officialNow => (widget.clock ?? DateTime.now)();\n  late final OfficialDashboardClient _officialDashboardClient = OfficialDashboardClient(\n      _httpClient, clock: () => _officialNow);\n  String get _officialCountryCode => _selectedLocation.countryCode;\n  String get _officialSynopsisPlace => _officialCountryCode == 'AG'\n      ? (_selectedArea == 'Barbuda' ? 'Barbuda' : 'Antigua')\n      : officialCountryNames[_officialCountryCode] ?? _selectedLocation.name;\n"
      },
      {
        "start": 9428,
        "length": 0,
        "replacement": "  bool _refreshOfficialAgain = false;\n"
      },
      {
        "start": 9855,
        "length": 66,
        "replacement": "  static const Duration _warningInterval = Duration(minutes: 1);\n"
      },
      {
        "start": 9990,
        "length": 78,
        "replacement": "  static const Duration _officialTemperatureInterval = Duration(minutes: 1);\n"
      },
      {
        "start": 10838,
        "length": 32,
        "replacement": "    final now = _officialNow;\n"
      },
      {
        "start": 12289,
        "length": 27,
        "replacement": "      await _refreshAll(forceOfficial: true);\n"
      },
      {
        "start": 12505,
        "length": 21,
        "replacement": "      _refreshAll(forceOfficial: true);\n"
      },
      {
        "start": 12848,
        "length": 100,
        "replacement": "    final report = previous.validCachedAlertsAt(_officialNow, fallbackCheckedAt: _alertsChecked);\n"
      },
      {
        "start": 13267,
        "length": 57,
        "replacement": "  Future<void> _refreshAll({bool force = false, bool forceOfficial = false}) async {\n"
      },
      {
        "start": 13522,
        "length": 29,
        "replacement": "    if (_refreshing) {\n      if (force || forceOfficial) _refreshOfficialAgain = true;\n      return;\n    }\n"
      },
      {
        "start": 13576,
        "length": 0,
        "replacement": "    if (force || forceOfficial) _officialDashboardClient.requestFresh(_officialCountryCode);\n"
      },
      {
        "start": 13613,
        "length": 32,
        "replacement": "    final now = _officialNow;\n"
      },
      {
        "start": 13646,
        "length": 17,
        "replacement": "    if (force || forceOfficial ||\n"
      },
      {
        "start": 13856,
        "length": 17,
        "replacement": "    if (force || forceOfficial ||\n"
      },
      {
        "start": 14066,
        "length": 17,
        "replacement": "    if (force || forceOfficial ||\n"
      },
      {
        "start": 14557,
        "length": 17,
        "replacement": "    if (force || forceOfficial ||\n"
      },
      {
        "start": 15067,
        "length": 0,
        "replacement": "      if (_refreshOfficialAgain && mounted) {\n        _refreshOfficialAgain = false;\n        unawaited(_refreshAll(forceOfficial: true));\n      }\n\n"
      },
      {
        "start": 15178,
        "length": 0,
        "replacement": "    if (_officialCountryCode != 'AG') return;\n    final country = _officialCountryCode;\n"
      },
      {
        "start": 16206,
        "length": 121,
        "replacement": "      if (!mounted || country != _officialCountryCode) return;\n      final restored = report.validCachedAlertsAt(_officialNow, fallbackCheckedAt: saved);\n      if (_officialAlertReport != null &&\n          (_isOlderOfficialAlertReport(restored) || restored.sourceMetadata['checked_at'] == null)) {\n        final merged = _officialAlertReport!.retainingUnverifiedAlerts(restored, now: _officialNow);\n        setState(() {\n          _officialAlertReport = merged;\n          activeOfficialAlerts = merged.alerts;\n          officialAlertStatus = merged.statusText();\n        });\n        return;\n      }\n"
      },
      {
        "start": 16662,
        "length": 70,
        "replacement": "  Future<void> _storeOfficialAlerts(OfficialAlertFeed report, {String country = 'AG'}) async {\n    if (country != 'AG') return;\n"
      },
      {
        "start": 17064,
        "length": 111,
        "replacement": "      await prefs.setInt('seapoint_official_alert_report_received_v2', _officialNow.millisecondsSinceEpoch);\n"
      },
      {
        "start": 17431,
        "length": 103,
        "replacement": "        await prefs.setInt('seapoint_official_alerts_checked', _officialNow.millisecondsSinceEpoch);\n"
      },
      {
        "start": 36330,
        "length": 0,
        "replacement": "    if (_officialCountryCode != 'AG') return;\n    final country = _officialCountryCode;\n"
      },
      {
        "start": 36602,
        "length": 28,
        "replacement": "      if (!mounted || country != _officialCountryCode ||\n          _officialWeatherReport != null &&\n          !_officialWeatherSaved && !report.issuedAt.isAfter(_officialWeatherReport!.issuedAt)) {\n        return;\n      }\n"
      },
      {
        "start": 37046,
        "length": 0,
        "replacement": "    final country = _officialCountryCode;\n"
      },
      {
        "start": 37056,
        "length": 451,
        "replacement": "      final report = await _officialDashboardClient.weather(country, onSaved: (saved) {\n        if (!mounted || country != _officialCountryCode ||\n            !saved.isValidAt(_officialNow) ||\n            _officialWeatherReport != null && saved.issuedAt.isBefore(_officialWeatherReport!.issuedAt)) {\n          return;\n"
      },
      {
        "start": 37517,
        "length": 546,
        "replacement": "        setState(() {\n          _officialWeatherReport = saved;\n          _officialWeatherSaved = true;\n          _officialOutlook = saved.synopsis;\n          _officialBulletinChecked = saved.checkedAt;\n          officialHighTempC = saved.highC;\n          officialLowTempC = saved.lowC;\n        });\n      });\n      if (!mounted || country != _officialCountryCode) return;\n      if (!report.isValidAt(_officialNow) ||\n          _officialWeatherReport != null && report.issuedAt.isBefore(_officialWeatherReport!.issuedAt)) {\n        throw const FormatException('Official bulletin is out of date');\n"
      },
      {
        "start": 38071,
        "length": 108,
        "replacement": ""
      },
      {
        "start": 38240,
        "length": 53,
        "replacement": "        _officialWeatherSaved = report.serverSaved;\n"
      },
      {
        "start": 38745,
        "length": 21,
        "replacement": "      if (mounted && country == _officialCountryCode) {\n"
      },
      {
        "start": 39138,
        "length": 57,
        "replacement": "      _officialNow, fallbackCheckedAt: _alertsChecked,\n"
      },
      {
        "start": 39789,
        "length": 0,
        "replacement": "  Future<http.Response> _requestOfficialAlerts() async {\n    final country = _officialCountryCode;\n    for (var attempt = 0; attempt < 3; attempt++) {\n      try {\n        final response = await _officialDashboardClient.alerts(country, onSaved: (saved) {\n          if (!mounted || country != _officialCountryCode) return;\n          final report = parseOfficialAlertResponse(saved.statusCode, saved.body)\n              .validCachedAlertsAt(_officialNow)\n              .retainingUnverifiedAlerts(_officialAlertReport, now: _officialNow);\n          if (_isOlderOfficialAlertReport(report)) return;\n          setState(() {\n            _officialAlertReport = report;\n            _officialAlertsAreCached = true;\n            activeOfficialAlerts = report.alerts;\n            officialAlertStatus = report.statusText(cached: true);\n          });\n        });\n        if (!mounted ||\n            !const [202, 502, 504].contains(response.statusCode) ||\n            attempt == 2) {\n          return response;\n        }\n      } on TimeoutException {\n        if (!mounted || attempt == 2) {\n          rethrow;\n        }\n      }\n      await Future<void>.delayed(const Duration(seconds: 2));\n    }\n    throw StateError('Official alert refresh did not finish');\n  }\n\n"
      },
      {
        "start": 39834,
        "length": 0,
        "replacement": "    final country = _officialCountryCode;\n"
      },
      {
        "start": 40007,
        "length": 171,
        "replacement": "      final response = await _requestOfficialAlerts();\n      if (!mounted || country != _officialCountryCode) return;\n"
      },
      {
        "start": 40412,
        "length": 41,
        "replacement": "      final receivedAt = _officialNow;\n"
      },
      {
        "start": 40788,
        "length": 0,
        "replacement": "      if (_isOlderOfficialAlertReport(report)) return;\n"
      },
      {
        "start": 40884,
        "length": 42,
        "replacement": "        _officialAlertsAreCached = report.sourceMetadata['snapshot_saved'] == true;\n"
      },
      {
        "start": 41033,
        "length": 42,
        "replacement": "      await _storeOfficialAlerts(report, country: country);\n"
      },
      {
        "start": 41140,
        "length": 42,
        "replacement": "      if (country == _officialCountryCode) _officialAlertRefreshUnavailable();\n"
      },
      {
        "start": 41188,
        "length": 0,
        "replacement": "  }\n\n  bool _isOlderOfficialAlertReport(OfficialAlertFeed report) {\n    final previous = DateTime.tryParse(_officialAlertReport?.sourceMetadata['checked_at']?.toString() ?? '');\n    final incoming = DateTime.tryParse(report.sourceMetadata['checked_at']?.toString() ?? '');\n    return previous != null && incoming != null && incoming.isBefore(previous);\n"
      },
      {
        "start": 50985,
        "length": 350,
        "replacement": ""
      },
      {
        "start": 51361,
        "length": 750,
        "replacement": "    final url = await selectOfficialWeatherLink(\n      context,\n      alerts: List<String>.of(activeOfficialAlerts),\n      alertUrl: _officialAlertUrl,\n"
      },
      {
        "start": 52118,
        "length": 129,
        "replacement": "    if (url != null) await launchUrl(Uri.parse(url));\n"
      },
      {
        "start": 70214,
        "length": 69,
        "replacement": "        _officialWeatherReport?.isValidAt(_officialNow) == true &&\n"
      },
      {
        "start": 71426,
        "length": 73,
        "replacement": "    final weatherStatus = WeatherDataStatus(name: 'Weather', checkedAt: _weatherChecked,\n        validAt: _weatherSourceTime, saved: _weatherSaved,\n        failed: _weatherFailed, loading: _weatherLoading);\n    final marineStatus = WeatherDataStatus(name: 'Marine', checkedAt: _marineChecked,\n        validAt: _marineSourceTime, saved: _marineSaved,\n        failed: _marineFailed, loading: _marineLoading);\n    final officialCurrent = official?.isValidAt(_officialNow) == true;\n"
      },
      {
        "start": 73193,
        "length": 641,
        "replacement": "                const SizedBox(height: 14),\n"
      },
      {
        "start": 73995,
        "length": 50,
        "replacement": "                  bulletinStatus: '',\n"
      },
      {
        "start": 74131,
        "length": 56,
        "replacement": "                  outlookText: _officialOutlook.isEmpty || !officialCurrent\n"
      },
      {
        "start": 74241,
        "length": 81,
        "replacement": "                          ? 'Official forecast unavailable.'\n"
      },
      {
        "start": 74392,
        "length": 202,
        "replacement": "                      : officialWeatherSynopsis(_officialOutlook, place: _officialSynopsisPlace),\n"
      },
      {
        "start": 74672,
        "length": 0,
        "replacement": "                      '$bulletinStatus\\n'\n                      '${weatherStatus.textAt(DateTime.now())}\\n'\n                      '${marineStatus.textAt(DateTime.now())}\\n'\n"
      }
    ],
    "alternate_versions": [
      {
        "path": "lib/main.dart",
        "backup_name": "main.dart",
        "before_sha256": "628a5d9cda63361ddfb6fed137146a24c1a5c021db26b3caa29d65a7ce273d63",
        "after_sha256": "ab203750f244d793447e0bf6405d45febd0166d04c427a72e0fdb9010509a6c2",
        "patches": [
          {
            "start": 531,
            "length": 0,
            "replacement": "import 'official_dashboard_client.dart';\nimport 'official_weather_links.dart';\n"
          },
          {
            "start": 2515,
            "length": 0,
            "replacement": "  final String countryCode;\n"
          },
          {
            "start": 2600,
            "length": 0,
            "replacement": "      {this.countryCode = 'AG'}\n"
          },
          {
            "start": 2659,
            "length": 58,
            "replacement": "  const MarineDashboard({super.key, this.weatherClient, this.clock});\n"
          },
          {
            "start": 2753,
            "length": 0,
            "replacement": "  final DateTime Function()? clock;\n"
          },
          {
            "start": 7551,
            "length": 0,
            "replacement": "  DateTime get _officialNow => (widget.clock ?? DateTime.now)();\n  late final OfficialDashboardClient _officialDashboardClient = OfficialDashboardClient(\n      _httpClient, clock: () => _officialNow);\n  String get _officialCountryCode => _selectedLocation.countryCode;\n  String get _officialSynopsisPlace => _officialCountryCode == 'AG'\n      ? (_selectedArea == 'Barbuda' ? 'Barbuda' : 'Antigua')\n      : officialCountryNames[_officialCountryCode] ?? _selectedLocation.name;\n"
          },
          {
            "start": 9428,
            "length": 0,
            "replacement": "  bool _refreshOfficialAgain = false;\n"
          },
          {
            "start": 9855,
            "length": 66,
            "replacement": "  static const Duration _warningInterval = Duration(minutes: 1);\n"
          },
          {
            "start": 9990,
            "length": 78,
            "replacement": "  static const Duration _officialTemperatureInterval = Duration(minutes: 1);\n"
          },
          {
            "start": 10838,
            "length": 32,
            "replacement": "    final now = _officialNow;\n"
          },
          {
            "start": 12289,
            "length": 27,
            "replacement": "      await _refreshAll(forceOfficial: true);\n"
          },
          {
            "start": 12505,
            "length": 21,
            "replacement": "      _refreshAll(forceOfficial: true);\n"
          },
          {
            "start": 12848,
            "length": 100,
            "replacement": "    final report = previous.validCachedAlertsAt(_officialNow, fallbackCheckedAt: _alertsChecked);\n"
          },
          {
            "start": 13267,
            "length": 57,
            "replacement": "  Future<void> _refreshAll({bool force = false, bool forceOfficial = false}) async {\n"
          },
          {
            "start": 13522,
            "length": 29,
            "replacement": "    if (_refreshing) {\n      if (force || forceOfficial) _refreshOfficialAgain = true;\n      return;\n    }\n"
          },
          {
            "start": 13576,
            "length": 0,
            "replacement": "    if (force || forceOfficial) _officialDashboardClient.requestFresh(_officialCountryCode);\n"
          },
          {
            "start": 13613,
            "length": 32,
            "replacement": "    final now = _officialNow;\n"
          },
          {
            "start": 13646,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 13856,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 14066,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 14557,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 15067,
            "length": 0,
            "replacement": "      if (_refreshOfficialAgain && mounted) {\n        _refreshOfficialAgain = false;\n        unawaited(_refreshAll(forceOfficial: true));\n      }\n\n"
          },
          {
            "start": 15178,
            "length": 0,
            "replacement": "    if (_officialCountryCode != 'AG') return;\n    final country = _officialCountryCode;\n"
          },
          {
            "start": 16206,
            "length": 121,
            "replacement": "      if (!mounted || country != _officialCountryCode) return;\n      final restored = report.validCachedAlertsAt(_officialNow, fallbackCheckedAt: saved);\n      if (_officialAlertReport != null &&\n          (_isOlderOfficialAlertReport(restored) || restored.sourceMetadata['checked_at'] == null)) {\n        final merged = _officialAlertReport!.retainingUnverifiedAlerts(restored, now: _officialNow);\n        setState(() {\n          _officialAlertReport = merged;\n          activeOfficialAlerts = merged.alerts;\n          officialAlertStatus = merged.statusText();\n        });\n        return;\n      }\n"
          },
          {
            "start": 16662,
            "length": 70,
            "replacement": "  Future<void> _storeOfficialAlerts(OfficialAlertFeed report, {String country = 'AG'}) async {\n    if (country != 'AG') return;\n"
          },
          {
            "start": 17064,
            "length": 111,
            "replacement": "      await prefs.setInt('seapoint_official_alert_report_received_v2', _officialNow.millisecondsSinceEpoch);\n"
          },
          {
            "start": 17431,
            "length": 103,
            "replacement": "        await prefs.setInt('seapoint_official_alerts_checked', _officialNow.millisecondsSinceEpoch);\n"
          },
          {
            "start": 36330,
            "length": 0,
            "replacement": "    if (_officialCountryCode != 'AG') return;\n    final country = _officialCountryCode;\n"
          },
          {
            "start": 36602,
            "length": 28,
            "replacement": "      if (!mounted || country != _officialCountryCode ||\n          _officialWeatherReport != null &&\n          !_officialWeatherSaved && !report.issuedAt.isAfter(_officialWeatherReport!.issuedAt)) {\n        return;\n      }\n"
          },
          {
            "start": 37046,
            "length": 0,
            "replacement": "    final country = _officialCountryCode;\n"
          },
          {
            "start": 37056,
            "length": 451,
            "replacement": "      final report = await _officialDashboardClient.weather(country, onSaved: (saved) {\n        if (!mounted || country != _officialCountryCode ||\n            !saved.isValidAt(_officialNow) ||\n            _officialWeatherReport != null && saved.issuedAt.isBefore(_officialWeatherReport!.issuedAt)) {\n          return;\n"
          },
          {
            "start": 37517,
            "length": 546,
            "replacement": "        setState(() {\n          _officialWeatherReport = saved;\n          _officialWeatherSaved = true;\n          _officialOutlook = saved.synopsis;\n          _officialBulletinChecked = saved.checkedAt;\n          officialHighTempC = saved.highC;\n          officialLowTempC = saved.lowC;\n        });\n      });\n      if (!mounted || country != _officialCountryCode) return;\n      if (!report.isValidAt(_officialNow) ||\n          _officialWeatherReport != null && report.issuedAt.isBefore(_officialWeatherReport!.issuedAt)) {\n        throw const FormatException('Official bulletin is out of date');\n"
          },
          {
            "start": 38071,
            "length": 108,
            "replacement": ""
          },
          {
            "start": 38240,
            "length": 53,
            "replacement": "        _officialWeatherSaved = report.serverSaved;\n"
          },
          {
            "start": 38745,
            "length": 21,
            "replacement": "      if (mounted && country == _officialCountryCode) {\n"
          },
          {
            "start": 39138,
            "length": 57,
            "replacement": "      _officialNow, fallbackCheckedAt: _alertsChecked,\n"
          },
          {
            "start": 39846,
            "length": 0,
            "replacement": "    final country = _officialCountryCode;\n"
          },
          {
            "start": 39910,
            "length": 149,
            "replacement": "        final response = await _officialDashboardClient.alerts(country, onSaved: (saved) {\n          if (!mounted || country != _officialCountryCode) return;\n          final report = parseOfficialAlertResponse(saved.statusCode, saved.body)\n              .validCachedAlertsAt(_officialNow)\n              .retainingUnverifiedAlerts(_officialAlertReport, now: _officialNow);\n          if (_isOlderOfficialAlertReport(report)) return;\n          setState(() {\n            _officialAlertReport = report;\n            _officialAlertsAreCached = true;\n            activeOfficialAlerts = report.alerts;\n            officialAlertStatus = report.statusText(cached: true);\n          });\n        });\n"
          },
          {
            "start": 40504,
            "length": 0,
            "replacement": "    final country = _officialCountryCode;\n"
          },
          {
            "start": 40732,
            "length": 28,
            "replacement": "      if (!mounted || country != _officialCountryCode) return;\n"
          },
          {
            "start": 40994,
            "length": 41,
            "replacement": "      final receivedAt = _officialNow;\n"
          },
          {
            "start": 41370,
            "length": 0,
            "replacement": "      if (_isOlderOfficialAlertReport(report)) return;\n"
          },
          {
            "start": 41466,
            "length": 42,
            "replacement": "        _officialAlertsAreCached = report.sourceMetadata['snapshot_saved'] == true;\n"
          },
          {
            "start": 41615,
            "length": 42,
            "replacement": "      await _storeOfficialAlerts(report, country: country);\n"
          },
          {
            "start": 41722,
            "length": 42,
            "replacement": "      if (country == _officialCountryCode) _officialAlertRefreshUnavailable();\n"
          },
          {
            "start": 41770,
            "length": 0,
            "replacement": "  }\n\n  bool _isOlderOfficialAlertReport(OfficialAlertFeed report) {\n    final previous = DateTime.tryParse(_officialAlertReport?.sourceMetadata['checked_at']?.toString() ?? '');\n    final incoming = DateTime.tryParse(report.sourceMetadata['checked_at']?.toString() ?? '');\n    return previous != null && incoming != null && incoming.isBefore(previous);\n"
          },
          {
            "start": 51567,
            "length": 350,
            "replacement": ""
          },
          {
            "start": 51943,
            "length": 750,
            "replacement": "    final url = await selectOfficialWeatherLink(\n      context,\n      alerts: List<String>.of(activeOfficialAlerts),\n      alertUrl: _officialAlertUrl,\n"
          },
          {
            "start": 52700,
            "length": 129,
            "replacement": "    if (url != null) await launchUrl(Uri.parse(url));\n"
          },
          {
            "start": 70796,
            "length": 69,
            "replacement": "        _officialWeatherReport?.isValidAt(_officialNow) == true &&\n"
          },
          {
            "start": 72415,
            "length": 73,
            "replacement": "    final officialCurrent = official?.isValidAt(_officialNow) == true;\n"
          },
          {
            "start": 74387,
            "length": 50,
            "replacement": "                  bulletinStatus: '',\n"
          },
          {
            "start": 74523,
            "length": 56,
            "replacement": "                  outlookText: _officialOutlook.isEmpty || !officialCurrent\n"
          },
          {
            "start": 74633,
            "length": 81,
            "replacement": "                          ? 'Official forecast unavailable.'\n"
          },
          {
            "start": 74784,
            "length": 202,
            "replacement": "                      : officialWeatherSynopsis(_officialOutlook, place: _officialSynopsisPlace),\n"
          },
          {
            "start": 75064,
            "length": 0,
            "replacement": "                      '$bulletinStatus\\n'\n"
          }
        ]
      },
      {
        "path": "lib/main.dart",
        "backup_name": "main.dart",
        "before_sha256": "34e435338e2eb3f21975c5bae582c6475563df8f703a6703e5791291d3400170",
        "after_sha256": "ab203750f244d793447e0bf6405d45febd0166d04c427a72e0fdb9010509a6c2",
        "patches": [
          {
            "start": 572,
            "length": 0,
            "replacement": "import 'official_weather_links.dart';\n"
          },
          {
            "start": 10053,
            "length": 0,
            "replacement": "  bool _refreshOfficialAgain = false;\n"
          },
          {
            "start": 14207,
            "length": 29,
            "replacement": "    if (_refreshing) {\n      if (force || forceOfficial) _refreshOfficialAgain = true;\n      return;\n    }\n"
          },
          {
            "start": 14261,
            "length": 0,
            "replacement": "    if (force || forceOfficial) _officialDashboardClient.requestFresh(_officialCountryCode);\n"
          },
          {
            "start": 14329,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 14539,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 15784,
            "length": 0,
            "replacement": "      if (_refreshOfficialAgain && mounted) {\n        _refreshOfficialAgain = false;\n        unawaited(_refreshAll(forceOfficial: true));\n      }\n\n"
          },
          {
            "start": 17165,
            "length": 0,
            "replacement": "      if (_officialAlertReport != null &&\n          (_isOlderOfficialAlertReport(restored) || restored.sourceMetadata['checked_at'] == null)) {\n        final merged = _officialAlertReport!.retainingUnverifiedAlerts(restored, now: _officialNow);\n        setState(() {\n          _officialAlertReport = merged;\n          activeOfficialAlerts = merged.alerts;\n          officialAlertStatus = merged.statusText();\n        });\n        return;\n      }\n"
          },
          {
            "start": 37582,
            "length": 63,
            "replacement": "      if (!mounted || country != _officialCountryCode ||\n          _officialWeatherReport != null &&\n          !_officialWeatherSaved && !report.issuedAt.isAfter(_officialWeatherReport!.issuedAt)) {\n        return;\n      }\n"
          },
          {
            "start": 53624,
            "length": 350,
            "replacement": ""
          },
          {
            "start": 54000,
            "length": 750,
            "replacement": "    final url = await selectOfficialWeatherLink(\n      context,\n      alerts: List<String>.of(activeOfficialAlerts),\n      alertUrl: _officialAlertUrl,\n"
          },
          {
            "start": 54757,
            "length": 129,
            "replacement": "    if (url != null) await launchUrl(Uri.parse(url));\n"
          },
          {
            "start": 76440,
            "length": 50,
            "replacement": "                  bulletinStatus: '',\n"
          },
          {
            "start": 76576,
            "length": 56,
            "replacement": "                  outlookText: _officialOutlook.isEmpty || !officialCurrent\n"
          },
          {
            "start": 76686,
            "length": 81,
            "replacement": "                          ? 'Official forecast unavailable.'\n"
          },
          {
            "start": 76837,
            "length": 264,
            "replacement": "                      : officialWeatherSynopsis(_officialOutlook, place: _officialSynopsisPlace),\n"
          },
          {
            "start": 77179,
            "length": 0,
            "replacement": "                      '$bulletinStatus\\n'\n"
          }
        ]
      },
      {
        "path": "lib/main.dart",
        "backup_name": "main.dart",
        "before_sha256": "58c52c8fb15e60d841a8b3936719a056ff3a63d47f949ceaa7438f5a5e9d3709",
        "after_sha256": "ab203750f244d793447e0bf6405d45febd0166d04c427a72e0fdb9010509a6c2",
        "patches": [
          {
            "start": 531,
            "length": 0,
            "replacement": "import 'official_dashboard_client.dart';\nimport 'official_weather_links.dart';\n"
          },
          {
            "start": 2515,
            "length": 0,
            "replacement": "  final String countryCode;\n"
          },
          {
            "start": 2600,
            "length": 0,
            "replacement": "      {this.countryCode = 'AG'}\n"
          },
          {
            "start": 2659,
            "length": 58,
            "replacement": "  const MarineDashboard({super.key, this.weatherClient, this.clock});\n"
          },
          {
            "start": 2753,
            "length": 0,
            "replacement": "  final DateTime Function()? clock;\n"
          },
          {
            "start": 7551,
            "length": 0,
            "replacement": "  DateTime get _officialNow => (widget.clock ?? DateTime.now)();\n  late final OfficialDashboardClient _officialDashboardClient = OfficialDashboardClient(\n      _httpClient, clock: () => _officialNow);\n  String get _officialCountryCode => _selectedLocation.countryCode;\n  String get _officialSynopsisPlace => _officialCountryCode == 'AG'\n      ? (_selectedArea == 'Barbuda' ? 'Barbuda' : 'Antigua')\n      : officialCountryNames[_officialCountryCode] ?? _selectedLocation.name;\n"
          },
          {
            "start": 9428,
            "length": 0,
            "replacement": "  bool _refreshOfficialAgain = false;\n"
          },
          {
            "start": 9855,
            "length": 66,
            "replacement": "  static const Duration _warningInterval = Duration(minutes: 1);\n"
          },
          {
            "start": 9990,
            "length": 78,
            "replacement": "  static const Duration _officialTemperatureInterval = Duration(minutes: 1);\n"
          },
          {
            "start": 10838,
            "length": 32,
            "replacement": "    final now = _officialNow;\n"
          },
          {
            "start": 12289,
            "length": 27,
            "replacement": "      await _refreshAll(forceOfficial: true);\n"
          },
          {
            "start": 12505,
            "length": 21,
            "replacement": "      _refreshAll(forceOfficial: true);\n"
          },
          {
            "start": 12848,
            "length": 100,
            "replacement": "    final report = previous.validCachedAlertsAt(_officialNow, fallbackCheckedAt: _alertsChecked);\n"
          },
          {
            "start": 13267,
            "length": 57,
            "replacement": "  Future<void> _refreshAll({bool force = false, bool forceOfficial = false}) async {\n"
          },
          {
            "start": 13522,
            "length": 29,
            "replacement": "    if (_refreshing) {\n      if (force || forceOfficial) _refreshOfficialAgain = true;\n      return;\n    }\n"
          },
          {
            "start": 13576,
            "length": 0,
            "replacement": "    if (force || forceOfficial) _officialDashboardClient.requestFresh(_officialCountryCode);\n"
          },
          {
            "start": 13613,
            "length": 32,
            "replacement": "    final now = _officialNow;\n"
          },
          {
            "start": 13646,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 13856,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 14066,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 14557,
            "length": 17,
            "replacement": "    if (force || forceOfficial ||\n"
          },
          {
            "start": 15067,
            "length": 0,
            "replacement": "      if (_refreshOfficialAgain && mounted) {\n        _refreshOfficialAgain = false;\n        unawaited(_refreshAll(forceOfficial: true));\n      }\n\n"
          },
          {
            "start": 15178,
            "length": 0,
            "replacement": "    if (_officialCountryCode != 'AG') return;\n    final country = _officialCountryCode;\n"
          },
          {
            "start": 16206,
            "length": 121,
            "replacement": "      if (!mounted || country != _officialCountryCode) return;\n      final restored = report.validCachedAlertsAt(_officialNow, fallbackCheckedAt: saved);\n      if (_officialAlertReport != null &&\n          (_isOlderOfficialAlertReport(restored) || restored.sourceMetadata['checked_at'] == null)) {\n        final merged = _officialAlertReport!.retainingUnverifiedAlerts(restored, now: _officialNow);\n        setState(() {\n          _officialAlertReport = merged;\n          activeOfficialAlerts = merged.alerts;\n          officialAlertStatus = merged.statusText();\n        });\n        return;\n      }\n"
          },
          {
            "start": 16662,
            "length": 70,
            "replacement": "  Future<void> _storeOfficialAlerts(OfficialAlertFeed report, {String country = 'AG'}) async {\n    if (country != 'AG') return;\n"
          },
          {
            "start": 17064,
            "length": 111,
            "replacement": "      await prefs.setInt('seapoint_official_alert_report_received_v2', _officialNow.millisecondsSinceEpoch);\n"
          },
          {
            "start": 17431,
            "length": 103,
            "replacement": "        await prefs.setInt('seapoint_official_alerts_checked', _officialNow.millisecondsSinceEpoch);\n"
          },
          {
            "start": 36330,
            "length": 0,
            "replacement": "    if (_officialCountryCode != 'AG') return;\n    final country = _officialCountryCode;\n"
          },
          {
            "start": 36602,
            "length": 28,
            "replacement": "      if (!mounted || country != _officialCountryCode ||\n          _officialWeatherReport != null &&\n          !_officialWeatherSaved && !report.issuedAt.isAfter(_officialWeatherReport!.issuedAt)) {\n        return;\n      }\n"
          },
          {
            "start": 37046,
            "length": 0,
            "replacement": "    final country = _officialCountryCode;\n"
          },
          {
            "start": 37056,
            "length": 451,
            "replacement": "      final report = await _officialDashboardClient.weather(country, onSaved: (saved) {\n        if (!mounted || country != _officialCountryCode ||\n            !saved.isValidAt(_officialNow) ||\n            _officialWeatherReport != null && saved.issuedAt.isBefore(_officialWeatherReport!.issuedAt)) {\n          return;\n"
          },
          {
            "start": 37517,
            "length": 546,
            "replacement": "        setState(() {\n          _officialWeatherReport = saved;\n          _officialWeatherSaved = true;\n          _officialOutlook = saved.synopsis;\n          _officialBulletinChecked = saved.checkedAt;\n          officialHighTempC = saved.highC;\n          officialLowTempC = saved.lowC;\n        });\n      });\n      if (!mounted || country != _officialCountryCode) return;\n      if (!report.isValidAt(_officialNow) ||\n          _officialWeatherReport != null && report.issuedAt.isBefore(_officialWeatherReport!.issuedAt)) {\n        throw const FormatException('Official bulletin is out of date');\n"
          },
          {
            "start": 38071,
            "length": 108,
            "replacement": ""
          },
          {
            "start": 38240,
            "length": 53,
            "replacement": "        _officialWeatherSaved = report.serverSaved;\n"
          },
          {
            "start": 38745,
            "length": 21,
            "replacement": "      if (mounted && country == _officialCountryCode) {\n"
          },
          {
            "start": 39138,
            "length": 57,
            "replacement": "      _officialNow, fallbackCheckedAt: _alertsChecked,\n"
          },
          {
            "start": 39789,
            "length": 0,
            "replacement": "  Future<http.Response> _requestOfficialAlerts() async {\n    final country = _officialCountryCode;\n    for (var attempt = 0; attempt < 3; attempt++) {\n      try {\n        final response = await _officialDashboardClient.alerts(country, onSaved: (saved) {\n          if (!mounted || country != _officialCountryCode) return;\n          final report = parseOfficialAlertResponse(saved.statusCode, saved.body)\n              .validCachedAlertsAt(_officialNow)\n              .retainingUnverifiedAlerts(_officialAlertReport, now: _officialNow);\n          if (_isOlderOfficialAlertReport(report)) return;\n          setState(() {\n            _officialAlertReport = report;\n            _officialAlertsAreCached = true;\n            activeOfficialAlerts = report.alerts;\n            officialAlertStatus = report.statusText(cached: true);\n          });\n        });\n        if (!mounted ||\n            !const [202, 502, 504].contains(response.statusCode) ||\n            attempt == 2) {\n          return response;\n        }\n      } on TimeoutException {\n        if (!mounted || attempt == 2) {\n          rethrow;\n        }\n      }\n      await Future<void>.delayed(const Duration(seconds: 2));\n    }\n    throw StateError('Official alert refresh did not finish');\n  }\n\n"
          },
          {
            "start": 39834,
            "length": 0,
            "replacement": "    final country = _officialCountryCode;\n"
          },
          {
            "start": 40007,
            "length": 171,
            "replacement": "      final response = await _requestOfficialAlerts();\n      if (!mounted || country != _officialCountryCode) return;\n"
          },
          {
            "start": 40412,
            "length": 41,
            "replacement": "      final receivedAt = _officialNow;\n"
          },
          {
            "start": 40788,
            "length": 0,
            "replacement": "      if (_isOlderOfficialAlertReport(report)) return;\n"
          },
          {
            "start": 40884,
            "length": 42,
            "replacement": "        _officialAlertsAreCached = report.sourceMetadata['snapshot_saved'] == true;\n"
          },
          {
            "start": 41033,
            "length": 42,
            "replacement": "      await _storeOfficialAlerts(report, country: country);\n"
          },
          {
            "start": 41140,
            "length": 42,
            "replacement": "      if (country == _officialCountryCode) _officialAlertRefreshUnavailable();\n"
          },
          {
            "start": 41188,
            "length": 0,
            "replacement": "  }\n\n  bool _isOlderOfficialAlertReport(OfficialAlertFeed report) {\n    final previous = DateTime.tryParse(_officialAlertReport?.sourceMetadata['checked_at']?.toString() ?? '');\n    final incoming = DateTime.tryParse(report.sourceMetadata['checked_at']?.toString() ?? '');\n    return previous != null && incoming != null && incoming.isBefore(previous);\n"
          },
          {
            "start": 50985,
            "length": 350,
            "replacement": ""
          },
          {
            "start": 51361,
            "length": 750,
            "replacement": "    final url = await selectOfficialWeatherLink(\n      context,\n      alerts: List<String>.of(activeOfficialAlerts),\n      alertUrl: _officialAlertUrl,\n"
          },
          {
            "start": 52118,
            "length": 129,
            "replacement": "    if (url != null) await launchUrl(Uri.parse(url));\n"
          },
          {
            "start": 70214,
            "length": 69,
            "replacement": "        _officialWeatherReport?.isValidAt(_officialNow) == true &&\n"
          },
          {
            "start": 71833,
            "length": 73,
            "replacement": "    final officialCurrent = official?.isValidAt(_officialNow) == true;\n"
          },
          {
            "start": 73805,
            "length": 50,
            "replacement": "                  bulletinStatus: '',\n"
          },
          {
            "start": 73941,
            "length": 56,
            "replacement": "                  outlookText: _officialOutlook.isEmpty || !officialCurrent\n"
          },
          {
            "start": 74051,
            "length": 81,
            "replacement": "                          ? 'Official forecast unavailable.'\n"
          },
          {
            "start": 74202,
            "length": 202,
            "replacement": "                      : officialWeatherSynopsis(_officialOutlook, place: _officialSynopsisPlace),\n"
          },
          {
            "start": 74482,
            "length": 0,
            "replacement": "                      '$bulletinStatus\\n'\n"
          }
        ]
      },
      {
        "path": "lib/main.dart",
        "backup_name": "main.dart",
        "before_sha256": "976df3c04def7b016e8a269f7f755bb39c3db00521f65a3889fed80afe4d3fea",
        "after_sha256": "ab203750f244d793447e0bf6405d45febd0166d04c427a72e0fdb9010509a6c2",
        "patches": [
          {
            "start": 572,
            "length": 0,
            "replacement": "import 'official_weather_links.dart';\n"
          },
          {
            "start": 54619,
            "length": 350,
            "replacement": ""
          },
          {
            "start": 54995,
            "length": 750,
            "replacement": "    final url = await selectOfficialWeatherLink(\n      context,\n      alerts: List<String>.of(activeOfficialAlerts),\n      alertUrl: _officialAlertUrl,\n"
          },
          {
            "start": 55752,
            "length": 129,
            "replacement": "    if (url != null) await launchUrl(Uri.parse(url));\n"
          }
        ]
      }
    ]
  },
  {
    "path": "lib/official_alert_feed.dart",
    "backup_name": "official_alert_feed.dart",
    "before_sha256": "3956b7edbe5905053de85a2cb873bf3c7a8ccef8a0a30559d2b45934cef88f91",
    "after_sha256": "4383920b659e370def36a0bfb6a8428111e0f5bf0f58315e3dee0f7c4b81bf84",
    "patches": [
      {
        "start": 7037,
        "length": 37,
        "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
      },
      {
        "start": 10289,
        "length": 78,
        "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
      },
      {
        "start": 10665,
        "length": 87,
        "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
      },
      {
        "start": 10758,
        "length": 81,
        "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No active alerts' : names;\n"
      }
    ],
    "alternate_versions": [
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "ab07e0a3a823ba903369ef9b73bfaaf52144b01677e904d1a689c1280adda63e",
        "after_sha256": "4383920b659e370def36a0bfb6a8428111e0f5bf0f58315e3dee0f7c4b81bf84",
        "patches": [
          {
            "start": 10466,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 10824,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 10890,
            "length": 81,
            "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No active alerts' : names;\n"
          }
        ]
      },
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "3e9cac7b4d7edd8a307c2090bdb09d1878cc05203821b837f644b63739ef3405",
        "after_sha256": "352e29dd1fc90e98d0d052c6e311c6d3feb20d188e6673829c5edc269c9733cc",
        "patches": [
          {
            "start": 7353,
            "length": 37,
            "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
          },
          {
            "start": 10605,
            "length": 78,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 10981,
            "length": 87,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 11074,
            "length": 81,
            "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No active alerts' : names;\n"
          }
        ]
      },
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "55d107cab84db98d49525aa1ca79b8f16420ef7f4966cf885a3b27a685cecb73",
        "after_sha256": "352e29dd1fc90e98d0d052c6e311c6d3feb20d188e6673829c5edc269c9733cc",
        "patches": [
          {
            "start": 10782,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 11140,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 11206,
            "length": 81,
            "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No active alerts' : names;\n"
          }
        ]
      },
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "b984de90cc616a63a1f9b3122af88a53b2a09998931c4bf5e51a88dc4868ce60",
        "after_sha256": "4383920b659e370def36a0bfb6a8428111e0f5bf0f58315e3dee0f7c4b81bf84",
        "patches": [
          {
            "start": 7037,
            "length": 37,
            "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
          },
          {
            "start": 10289,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 10647,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 10713,
            "length": 81,
            "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No active alerts' : names;\n"
          }
        ]
      },
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "1100001062e5df162365125febe3e16650bc02b6393e3a82f244373ff1261a10",
        "after_sha256": "352e29dd1fc90e98d0d052c6e311c6d3feb20d188e6673829c5edc269c9733cc",
        "patches": [
          {
            "start": 7353,
            "length": 37,
            "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
          },
          {
            "start": 10605,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 10963,
            "length": 60,
            "replacement": "      return alerts.isEmpty ? 'Check official alerts' : names;\n"
          },
          {
            "start": 11029,
            "length": 81,
            "replacement": "    if (effectiveStatus == 'ready') return alerts.isEmpty ? 'No active alerts' : names;\n"
          }
        ]
      }
    ]
  },
  {
    "path": "lib/weather_synopsis.dart",
    "backup_name": "weather_synopsis.dart",
    "before_sha256": "c3f9a41e288e26419bc310eebc42cf50c3e5828ea4488af0f01deb43cf867688",
    "after_sha256": "77b170c495748b4e21bdf47f6174f6b3b2bfe98c51ac972bd9c3995cf92b9711",
    "patches": [
      {
        "start": 0,
        "length": 0,
        "replacement": "import 'plain_weather_synopsis.dart';\n\n"
      },
      {
        "start": 2607,
        "length": 49,
        "replacement": "String officialWeatherSynopsis(String outlook, {String? place}) {\n"
      },
      {
        "start": 3448,
        "length": 95,
        "replacement": "    const plain = 'Drier air should bring more stable weather, with daytime showers still possible.';\n    return place == null || place.trim().isEmpty ? plain : '${place.trim()}: $plain';\n"
      },
      {
        "start": 3547,
        "length": 44,
        "replacement": "  final plain = plainWeatherSynopsis(_formatCompleteForecast(synopsis));\n  return place == null || place.trim().isEmpty ? plain : '${place.trim()}: $plain';\n"
      }
    ]
  },
  {
    "path": "lib/official_dashboard_client.dart",
    "backup_name": "official_dashboard_client.dart",
    "content": "import 'dart:async';\nimport 'dart:convert';\nimport 'package:http/http.dart' as http;\nimport 'official_weather_feed.dart';\nimport 'official_bulletin_source.dart';\n\nconst officialCountryNames = {'AG': 'Antigua and Barbuda'};\n\n/// A public source snapshot is a fast first read; its original source clocks\n/// and country identity remain authoritative, including during an outage.\nclass PublishedOfficialDashboard {\n  PublishedOfficialDashboard._(this.country, this.publishedAt, this.weather, this.alerts);\n  final String country;\n  final DateTime publishedAt;\n  final OfficialWeatherReport weather;\n  final Map<String, dynamic> alerts;\n\n  factory PublishedOfficialDashboard.fromJson(Map<String, dynamic> data,\n      {required String country, required DateTime now}) {\n    if (!officialCountryNames.containsKey(country) || data['schema_version'] != 1 ||\n        data['country_code'] != country || data['country_name'] != officialCountryNames[country]) {\n      throw const FormatException('Official bulletin country mismatch');\n    }\n    final published = DateTime.tryParse(data['published_at']?.toString() ?? '')?.toUtc();\n    if (published == null || published.difference(now) > const Duration(minutes: 2) ||\n        now.difference(published) > const Duration(hours: 48)) {\n      throw const FormatException('Invalid bulletin publication clock');\n    }\n    final rawWeather = data['weather'];\n    final rawAlerts = data['alerts'];\n    if (rawWeather is! Map<String, dynamic> || rawAlerts is! Map<String, dynamic> ||\n        rawWeather['country_code'] != country || rawAlerts['country_code'] != country ||\n        rawAlerts['checked'] is! Map || (rawAlerts['checked'] as Map).isEmpty ||\n        rawAlerts['alerts'] is! List ||\n        (rawAlerts['alerts'] as List).any((value) => value is! String || value.trim().isEmpty) ||\n        !const ['ready', 'partial', 'unavailable'].contains(rawAlerts['status'])) {\n      throw const FormatException('Incomplete official country snapshot');\n    }\n    final weather = OfficialWeatherReport.fromJson(rawWeather);\n    if (!weather.isValidAt(now)) throw const FormatException('Official bulletin is outside validity');\n    return PublishedOfficialDashboard._(country, published, weather,\n        Map.unmodifiable(rawAlerts));\n  }\n\n  bool isFreshAt(DateTime now) {\n    final checked = weather.checkedAt;\n    return now.difference(publishedAt) < const Duration(minutes: 5) &&\n        checked != null && now.difference(checked) < const Duration(minutes: 10) &&\n        checked.difference(now) <= const Duration(minutes: 2) && !weather.serverSaved;\n  }\n\n  OfficialWeatherReport savedWeather() => OfficialWeatherReport.fromJson({\n    ...weather.json, 'stale': true,\n  });\n\n  Map<String, dynamic> alertsAt(DateTime now, {bool saved = false}) {\n    final checked = alerts['checked'] as Map;\n    var stale = saved;\n    final checks = <String, dynamic>{};\n    for (final entry in checked.entries) {\n      if (entry.value is! Map) { stale = true; continue; }\n      final value = Map<String, dynamic>.from(entry.value as Map);\n      final stamp = DateTime.tryParse(value['checked_at']?.toString() ?? '')?.toUtc();\n      final limit = DateTime.tryParse(value['fresh_until']?.toString() ?? '')?.toUtc();\n      if (saved || value['cached'] == true ||\n          !const ['active', 'inactive'].contains(value['state']) ||\n          stamp == null || now.difference(stamp) > const Duration(minutes: 10) ||\n          stamp.difference(now) > const Duration(minutes: 2) ||\n          limit != null && !now.isBefore(limit)) {\n        stale = true;\n        value['cached'] = true;\n        value['state'] = 'unknown';\n        value['active'] = false;\n      }\n      checks[entry.key.toString()] = value;\n    }\n    final verified = checks.values.where((value) => value is Map &&\n        value['state'] != 'unknown' && value['cached'] != true).length;\n    return {...alerts, 'checked': checks,\n      'coverage': {'sources_total': checks.length, 'sources_verified': verified,\n        'sources_unknown': checks.length - verified},\n      if (stale) 'status': 'partial', 'snapshot_saved': stale,\n    };\n  }\n}\n\n/// Weather and alerts share one small country snapshot request. A slow alert\n/// source never blocks the separate weather response or dashboard rendering.\nclass OfficialDashboardClient {\n  OfficialDashboardClient(this.client, {DateTime Function()? clock,\n      this.checkMetOffice = true, Future<void> Function(Duration)? pause})\n      : clock = clock ?? DateTime.now,\n        pause = pause ?? Future<void>.delayed;\n  final http.Client client;\n  final DateTime Function() clock;\n  final bool checkMetOffice;\n  final Future<void> Function(Duration) pause;\n  final _directPending = <String, Future<OfficialWeatherReport?>>{};\n  final _directRecent = <String, OfficialWeatherReport?>{};\n  final _directRequested = <String, DateTime>{};\n  final _pending = <String, Future<PublishedOfficialDashboard?>>{};\n  final _recent = <String, PublishedOfficialDashboard?>{};\n  final _requested = <String, DateTime>{};\n  final _etags = <String, String>{};\n  final _bodies = <String, Map<String, dynamic>>{};\n\n  void requestFresh(String country) {\n    _country(country);\n    _directRequested.remove(country);\n    _requested.remove(country);\n  }\n\n  void _country(String code) {\n    if (!officialCountryNames.containsKey(code)) {\n      throw const FormatException('No official provider for selected country');\n    }\n  }\n\n  Future<OfficialWeatherReport?> _direct(String country) {\n    _country(country);\n    if (!checkMetOffice) return Future.value(null);\n    final pending = _directPending[country];\n    if (pending != null) return pending;\n    final last = _directRequested[country], old = _directRecent[country];\n    if (last != null && clock().difference(last) < const Duration(seconds: 20)) {\n      return Future.value(old?.isValidAt(clock()) == true ? old : null);\n    }\n    final task = _readDirect(country);\n    _directPending[country] = task;\n    task.whenComplete(() => _directPending.remove(country));\n    return task;\n  }\n\n  Future<OfficialWeatherReport?> _readDirect(String country) async {\n    try {\n      for (var attempt = 0; attempt < 3; attempt++) {\n        try {\n          final uri = Uri.parse(metOfficeBulletinUrl).replace(queryParameters: {\n            'seapoint_check': '${clock().toUtc().millisecondsSinceEpoch}-$attempt',\n          });\n          final response = await client.get(uri, headers: {'Cache-Control': 'no-cache'})\n              .timeout(const Duration(seconds: 8));\n          if (response.statusCode != 200) {\n            if (!const [408, 429, 500, 502, 503, 504].contains(response.statusCode)) return null;\n            throw StateError('Official source temporarily unavailable');\n          }\n          final value = parseMetOfficeBulletin(utf8.decode(response.bodyBytes, allowMalformed: true), clock());\n          final old = _directRecent[country];\n          if (old != null && old.isValidAt(clock()) && value.issuedAt.isBefore(old.issuedAt)) {\n            throw StateError('Official source returned an older issue');\n          }\n          _directRecent[country] = value;\n          return value;\n        } on FormatException {\n          return null;\n        } catch (_) {\n          if (attempt < 2) await pause(Duration(seconds: attempt + 1));\n        }\n      }\n      return null;\n    } finally {\n      _directRequested[country] = clock();\n    }\n  }\n\n  Future<http.Response> _server(String path) async {\n    for (var attempt = 0; attempt < 3; attempt++) {\n      try {\n        final response = await client.get(Uri.parse(\n            'https://seapoint-backend.onrender.com/$path'))\n            .timeout(const Duration(seconds: 12));\n        if (const [202, 502, 504].contains(response.statusCode)) {\n          throw TimeoutException('Official service is starting');\n        }\n        return response;\n      } on TimeoutException {\n        if (attempt == 2) rethrow;\n      } on http.ClientException {\n        if (attempt == 2) rethrow;\n      }\n      await pause(const Duration(seconds: 2));\n    }\n    throw StateError('Official service did not finish');\n  }\n\n  Future<PublishedOfficialDashboard?> _snapshot(String country) {\n    _country(country);\n    final pending = _pending[country];\n    if (pending != null) return pending;\n    final last = _requested[country];\n    if (last != null && clock().difference(last) < const Duration(seconds: 20)) {\n      final old = _recent[country];\n      return Future.value(old != null && old.weather.isValidAt(clock()) ? old : null);\n    }\n    final task = _readSnapshot(country);\n    _pending[country] = task;\n    task.whenComplete(() => _pending.remove(country));\n    return task;\n  }\n\n  Future<PublishedOfficialDashboard?> _readSnapshot(String country) async {\n    try {\n      final now = clock().toUtc();\n      final uri = Uri.parse('https://raw.githubusercontent.com/ajecv27/seapoint-backend/'\n          'weather-data/$country/latest.json').replace(queryParameters: {\n        'v': '${now.millisecondsSinceEpoch ~/ 60000}',\n      });\n      final response = await client.get(uri, headers: {\n        if (_etags[country] != null) 'If-None-Match': _etags[country]!,\n      }).timeout(const Duration(seconds: 5));\n      Map<String, dynamic>? data;\n      if (response.statusCode == 304) {\n        data = _bodies[country];\n      } else if (response.statusCode == 200) {\n        final decoded = jsonDecode(response.body);\n        if (decoded is Map<String, dynamic>) data = decoded;\n      }\n      if (data == null) throw const FormatException('Published bulletin unavailable');\n      final value = PublishedOfficialDashboard.fromJson(data, country: country, now: clock().toUtc());\n      final old = _recent[country];\n      if (old != null && old.weather.isValidAt(clock()) &&\n          (value.publishedAt.isBefore(old.publishedAt) ||\n           value.weather.issuedAt.isBefore(old.weather.issuedAt))) {\n        return old;\n      }\n      _recent[country] = value;\n      _bodies[country] = data;\n      final etag = response.headers['etag'];\n      if (etag != null) _etags[country] = etag;\n      return value;\n    } catch (_) {\n      // Revalidate retained source validity, never the time of this failed read.\n      final old = _recent[country];\n      return old != null && old.weather.isValidAt(clock()) ? old : null;\n    } finally {\n      _requested[country] = clock();\n    }\n  }\n\n  Future<OfficialWeatherReport> weather(String country,\n      {void Function(OfficialWeatherReport)? onSaved}) async {\n    final direct = await _direct(country);\n    if (direct != null) return direct;\n    final snapshot = await _snapshot(country);\n    if (snapshot != null && snapshot.isFreshAt(clock())) return snapshot.weather;\n    if (snapshot != null) onSaved?.call(snapshot.savedWeather());\n    try {\n      for (var attempt = 0; attempt < 5; attempt++) {\n        final response = await _server('official-weather');\n        final data = jsonDecode(response.body) as Map<String, dynamic>;\n        if (data['updating'] == true && attempt < 4) {\n          await pause(const Duration(seconds: 2));\n          continue;\n        }\n        if (response.statusCode != 200 && response.statusCode != 503) {\n          throw StateError('Official weather HTTP ${response.statusCode}');\n        }\n        final report = OfficialWeatherReport.fromJson(\n            data);\n        if (!report.isValidAt(clock())) throw const FormatException('Official weather expired');\n        return report;\n      }\n      throw StateError('Official bulletin still updating');\n    } catch (_) {\n      if (snapshot != null && snapshot.weather.isValidAt(clock())) return snapshot.savedWeather();\n      rethrow;\n    }\n  }\n\n  http.Response _alertResponse(PublishedOfficialDashboard snapshot, {bool saved = false}) {\n    final data = snapshot.alertsAt(clock(), saved: saved);\n    return http.Response(jsonEncode(data), 200, headers: {'content-type': 'application/json'});\n  }\n\n  Future<http.Response> alerts(String country,\n      {void Function(http.Response)? onSaved}) async {\n    final direct = await _direct(country);\n    http.Response withNational(http.Response response) => direct == null ? response : http.Response(\n        jsonEncode(mergeNationalMarineAlerts(direct, jsonDecode(response.body) as Map<String, dynamic>)),\n        200, headers: {'content-type': 'application/json'});\n    http.Response nationalOnly() => http.Response(jsonEncode(mergeNationalMarineAlerts(direct!, {})),\n        200, headers: {'content-type': 'application/json'});\n    if (direct != null) onSaved?.call(nationalOnly());\n    final snapshot = await _snapshot(country);\n    // Bulletin freshness cannot establish alert coverage: CAP and other\n    // products have their own validity limits and can fail independently.\n    if (snapshot != null && snapshot.isFreshAt(clock())) {\n      final response = _alertResponse(snapshot);\n      final coverage = jsonDecode(response.body) as Map<String, dynamic>;\n      if (coverage['status'] == 'ready' && coverage['snapshot_saved'] != true) {\n        return withNational(response);\n      }\n    }\n    if (snapshot != null) onSaved?.call(withNational(_alertResponse(snapshot, saved: true)));\n    try {\n      final response = await _server('alerts');\n      final data = jsonDecode(response.body);\n      if (!const [200, 503].contains(response.statusCode) || data is! Map ||\n          data['alerts'] is! List || data['checked'] is! Map || (data['checked'] as Map).isEmpty ||\n          !const ['ready', 'partial', 'unavailable'].contains(data['status'])) {\n        throw const FormatException('Official alert coverage is unavailable');\n      }\n      return withNational(response);\n    } catch (_) {\n      if (snapshot != null) return withNational(_alertResponse(snapshot, saved: true));\n      if (direct != null) return nationalOnly();\n      rethrow;\n    }\n  }\n}\n",
    "sha256": "ace3e3b2df1fe1aa196466c777f7207bd067c8b7236b54f2a383cca85fb5e865",
    "previous_sha256": [
      "8bf0dc19825ca2cc526f4c919d3a8ef1b3f0ebba808270c14cd476e5ac3dd747",
      "8bac01e1f6567c514f76e1481f966b928cdc057b0056472291cfb4301b184dcc",
      "6d6ef85ac0b8a356ec6a107cf7f78d497a8b2c36ce4e0f9edf82311a89ab091c"
    ]
  },
  {
    "path": "lib/plain_weather_synopsis.dart",
    "backup_name": "plain_weather_synopsis.dart",
    "content": "/// Adapt wording only: source places, hazards, numbers and uncertainty stay.\nString plainWeatherSynopsis(String source) {\n  var text = source.replaceAll(RegExp(r'\\s+'), ' ').trim();\n  if (text.isEmpty) return '';\n  final generic = RegExp(\n    r'^(?:available|some|lingering|shallow)?\\s*(?:low[- ]level\\s+)?'\n    r'moisture(?:\\s+pockets)?\\s+moving\\s+(?:across|through|into|over)\\s+'\n    r'the\\s+(?:region|area)(?:\\s+on\\s+the\\s+(?:prevailing\\s+)?'\n    r'(?<wind>light|moderate|fresh|strong)\\s+winds)?\\s+'\n    r'(?<modal>could|may|can|should|will)\\s+(?:trigger|produce|bring|support)\\s+'\n    r'(?<event>(?:(?:brief|passing|scattered|isolated|heavy|light|moderate)\\s+)*'\n    r'(?:shower activity|showers|rain|thunderstorms))'\n    r'(?<time>\\s+(?:today|tonight|tomorrow|this morning|this afternoon|this evening))?[.!?]?$',\n    caseSensitive: false);\n  final sentences = text.split(RegExp(r'(?<=[.!?])\\s+')).map((sentence) {\n    final frequent = RegExp(r'^An increase in low[- ]level pockets of moisture moving across the area on a '\n        r'moderate to fresh wind\\s*flow will maintain a (?:heightened|higher|increased) '\n        r'chance (?:for|of) (?:shower activity|showers) '\n        r'(?<place>over and around [^.!?]+?) frequently during the next '\n        r'(?<hours>\\d+) hours[.!?]?$', caseSensitive: false).firstMatch(sentence);\n    if (frequent != null) {\n      return 'Frequent showers are more likely ${frequent.namedGroup('place')} during the next '\n          '${frequent.namedGroup('hours')} hours, with moderate to brisk winds.';\n    }\n    final clouds = RegExp(r'^Low[- ]level cloud patches and pockets of moisture '\n        r'will continue to support ((?:(?:brief|passing|scattered|isolated|heavy|light)\\s+)*'\n        r'(?:showers|rain|thunderstorms))(\\s+across\\s+[^.!?]+)[.!?]?$',\n        caseSensitive: false).firstMatch(sentence);\n    if (clouds != null) {\n      final event = clouds[1]!;\n      return '${event[0].toUpperCase()}${event.substring(1)} will continue${clouds[2]}.';\n    }\n    final match = generic.firstMatch(sentence);\n    if (match == null) return sentence;\n    final event = match.namedGroup('event')!.toLowerCase().replaceAll('shower activity', 'showers');\n    final modal = match.namedGroup('modal')!.toLowerCase();\n    final likelihood = modal == 'will' ? 'expected' : modal == 'should' ? 'likely' : 'possible';\n    final verb = event.endsWith('showers') || event.endsWith('thunderstorms') ? 'are' : 'is';\n    final wind = match.namedGroup('wind');\n    final cause = wind == null ? 'moist air moves through the area'\n        : '${wind.toLowerCase()} winds bring in moist air';\n    return '${event[0].toUpperCase()}${event.substring(1)} $verb $likelihood'\n        '${match.namedGroup('time') ?? ''} as $cause.';\n  });\n  text = sentences.join(' ');\n  final terms = <String, String>{\n    r'\\blow[- ]level (?:pockets|patches) of moisture\\b': 'patches of moist air',\n    r'\\b(?:a\\s+)?moderate to fresh wind\\s*flow\\b': 'moderate to brisk winds',\n    r'\\bheightened chance (?:for|of)\\b': 'higher chance of',\n    r'\\b(?:available\\s+)?low[- ]level moisture(?: pockets)?\\b': 'moist air',\n    r'\\bmoisture pockets\\b': 'patches of moist air',\n    r'\\bavailable moisture\\b': 'moist air',\n    r'\\bshallow moisture\\b': 'a small amount of moist air',\n    r'\\bmoisture advection\\b': 'moist air moving in',\n    r'\\blow[- ]level wind\\s*flow\\b': 'winds near the ground',\n    r'\\bwindflow\\b': 'winds',\n    r'\\bwind flow\\b': 'winds',\n    r'\\bshower activity\\b': 'showers',\n    r'\\bconvective showers\\b': 'showers',\n    r'\\bconvective activity\\b': 'the growth of rain clouds',\n    r'\\bperiods of cloudiness\\b': 'cloudy spells',\n    r'\\binclement weather\\b': 'bad weather',\n  };\n  for (final entry in terms.entries) {\n    text = text.replaceAll(RegExp(entry.key, caseSensitive: false), entry.value);\n  }\n  text = text.replaceAllMapped(RegExp(r'\\bprevailing\\s+(light|moderate|fresh|strong)\\s+winds\\b',\n      caseSensitive: false), (m) => '${m[1]!.toLowerCase()} winds');\n  return text;\n}\n",
    "sha256": "06072f8342860bed2ff50d6d80e53a33fd184f5599d100863544fb9e41734a0e",
    "previous_sha256": [
      "c23d89845c06dd68fece89b58579768320fe759ce0f01ea2ad59ddd38550e972",
      "d538a8c9e789b37dbd3326be126a4add90e41fa812a8e6267fa799b4736ffe00"
    ]
  },
  {
    "path": "lib/official_weather_card.dart",
    "backup_name": "official_weather_card.dart",
    "before_sha256": "d8f73b3730911f0ed08f8ba4744332388bad462ea107ce726c19827b7a6c4c3b",
    "after_sha256": "897d7c5e7fbb4e89bc3958ddf0ad385bddf1b6a0b96b0d922f2f114d90c070d5",
    "patches": [
      {
        "start": 40,
        "length": 0,
        "replacement": "import 'official_alert_summary.dart';\n"
      },
      {
        "start": 119,
        "length": 82,
        "replacement": "/// Source timing and cache diagnostics stay in the source details tooltip.\n"
      },
      {
        "start": 2138,
        "length": 604,
        "replacement": "              OfficialAlertSummary(\n                warningStatus: warningStatus,\n                hasActiveWarnings: hasActiveWarnings,\n                marineNotice: marineNotice,\n"
      },
      {
        "start": 2759,
        "length": 267,
        "replacement": ""
      },
      {
        "start": 3561,
        "length": 232,
        "replacement": ""
      }
    ],
    "alternate_versions": [
      {
        "path": "lib/official_weather_card.dart",
        "backup_name": "official_weather_card.dart",
        "before_sha256": "51e72198b4ef620a65f959ac21d5c540175147295507672c99663f2b4fd9cb83",
        "after_sha256": "897d7c5e7fbb4e89bc3958ddf0ad385bddf1b6a0b96b0d922f2f114d90c070d5",
        "patches": [
          {
            "start": 40,
            "length": 0,
            "replacement": "import 'official_alert_summary.dart';\n"
          },
          {
            "start": 2132,
            "length": 604,
            "replacement": "              OfficialAlertSummary(\n                warningStatus: warningStatus,\n                hasActiveWarnings: hasActiveWarnings,\n                marineNotice: marineNotice,\n"
          },
          {
            "start": 2753,
            "length": 267,
            "replacement": ""
          }
        ]
      }
    ]
  },
  {
    "path": "lib/official_bulletin_source.dart",
    "backup_name": "official_bulletin_source.dart",
    "content": "import 'dart:convert';\nimport 'official_weather_feed.dart';\nimport 'plain_weather_synopsis.dart';\n\nconst metOfficeBulletinUrl = 'https://www.antiguamet.com/Daily_FCast.html';\n\n/// Read the national forecast itself. Fetch time never replaces issue/expiry.\nOfficialWeatherReport parseMetOfficeBulletin(String html, DateTime checkedAt) {\n  if (utf8.encode(html).length > 512 * 1024) {\n    throw const FormatException('Official bulletin exceeds size limit');\n  }\n  var text = html.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')\n      .replaceAll(RegExp(r'<(script|style)\\b[^>]*>.*?</\\1\\s*>',\n          caseSensitive: false, dotAll: true), ' ')\n      .replaceAll(RegExp(r'<[^>]*>'), ' ');\n  text = text.replaceAllMapped(RegExp(r'&(#x[0-9a-f]+|#\\d+|nbsp|amp|deg|quot|apos|lt|gt);',\n      caseSensitive: false), (match) {\n    final value = match[1]!.toLowerCase();\n    if (value.startsWith('#')) {\n      final number = value.startsWith('#x') ? int.tryParse(value.substring(2), radix: 16)\n          : int.tryParse(value.substring(1));\n      return number != null && number > 0 && number <= 0x10ffff\n          ? String.fromCharCode(number) : ' ';\n    }\n    return const {'nbsp': ' ', 'amp': '&', 'deg': '\u00b0', 'quot': '\"',\n      'apos': \"'\", 'lt': '<', 'gt': '>'}[value]!;\n  }).replaceAll(RegExp(r'\\s+'), ' ').trim();\n  if (!RegExp(r'Antigua\\s*(?:&|and)\\s*Barbuda\\s+National\\s+Forecast',\n      caseSensitive: false).hasMatch(text)) {\n    throw const FormatException('Official country forecast heading missing');\n  }\n  final issued = RegExp(r'Forecast issued at\\s+(\\d{1,2})(?::(\\d{2}))?\\s*(am|pm)\\s*,?\\s*'\n      r'(AST|BOT|UTC|GMT)?\\s*on\\s*(\\d{1,2})/(\\d{1,2})/(20\\d{2})',\n      caseSensitive: false).firstMatch(text);\n  final valid = RegExp(r'Valid up to\\s+(\\d{1,2})(?::(\\d{2}))?\\s*(am|pm)\\s+'\n      r'(?:(?:today|tomorrow)\\s+)?(?:(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\\s+)?'\n      r'(\\d{1,2})(?:st|nd|rd|th)?\\s+([a-z]+)\\s+(20\\d{2})',\n      caseSensitive: false).firstMatch(text);\n  if (issued == null || valid == null) throw const FormatException('Official forecast times missing');\n  int hour(RegExpMatch m) {\n    final h = int.parse(m[1]!), minute = int.parse(m[2] ?? '0');\n    if (h < 1 || h > 12 || minute > 59) throw const FormatException('Invalid source time');\n    return h % 12 + (m[3]!.toLowerCase() == 'pm' ? 12 : 0);\n  }\n  DateTime date(int year, int month, int day, int h, int minute, bool local) {\n    final value = DateTime.utc(year, month, day, h, minute);\n    if (value.year != year || value.month != month || value.day != day) {\n      throw const FormatException('Invalid source date');\n    }\n    return local ? value.add(const Duration(hours: 4)) : value;\n  }\n  final issuedAt = date(int.parse(issued[7]!), int.parse(issued[6]!), int.parse(issued[5]!),\n      hour(issued), int.parse(issued[2] ?? '0'), !const ['UTC', 'GMT'].contains(issued[4]?.toUpperCase()));\n  const months = ['january','february','march','april','may','june','july','august',\n    'september','october','november','december'];\n  final month = months.indexOf(valid[5]!.toLowerCase()) + 1;\n  if (month == 0) throw const FormatException('Invalid source month');\n  final validUntil = date(int.parse(valid[6]!), month, int.parse(valid[4]!),\n      hour(valid), int.parse(valid[2] ?? '0'), true);\n  String section(String heading) {\n    final match = RegExp('\\\\b$heading\\\\s*:\\\\s*(.*?)'\n        r'(?=\\b(?:Weather\\s+(?:today|tonight|tomorrow)|Winds|Seas|Rainfall[^:]{0,80}|'\n        r'Sunrise\\s+tomorrow|Sunset\\s+(?:today|tomorrow))\\s*:|Forecast issued at|$)',\n        caseSensitive: false).firstMatch(text);\n    return (match?[1] ?? '').trim();\n  }\n  final synopsis = section('Synopsis');\n  if (synopsis.isEmpty || synopsis.length > 3000) throw const FormatException('Synopsis missing');\n  double temperature(String label) {\n    final m = RegExp('\\\\b$label\\\\s+(-?\\\\d+(?:\\\\.\\\\d+)?)\\\\s*(?:o|\u00b0)?\\\\s*C\\\\b',\n        caseSensitive: false).firstMatch(text);\n    if (m == null) throw const FormatException('Official temperature missing');\n    final value = double.parse(m[1]!);\n    if (value < -20 || value > 60) throw const FormatException('Official temperature invalid');\n    return value;\n  }\n  final seas = section('Seas');\n  final notice = seas.split(RegExp(r'(?<=[.!?])\\s+')).where((s) =>\n      RegExp(r'\\bsmall\\s+craft\\b', caseSensitive: false).hasMatch(s)).join(' ');\n  final report = OfficialWeatherReport.fromJson({\n    'country_code': 'AG', 'source_url': metOfficeBulletinUrl, 'status': 'ready',\n    'stale': false, 'is_current': true, 'checked_at': checkedAt.toUtc().toIso8601String(),\n    'fetched_at': checkedAt.toUtc().toIso8601String(), 'direct_source': true,\n    'forecast': {'issued_at': issuedAt.toIso8601String(), 'valid_until': validUntil.toIso8601String(),\n      'synopsis': plainWeatherSynopsis(synopsis), 'source_synopsis': synopsis,\n      'synopsis_style': 'plain_language', 'high_c': temperature('High'), 'low_c': temperature('Low'),\n      'marine_notice': notice, 'seas': seas, 'winds': section('Winds'),\n      'weather_today': section(r'Weather\\s+today'), 'weather_tonight': section(r'Weather\\s+tonight')},\n  });\n  if (!report.isValidAt(checkedAt)) throw const FormatException('Official bulletin outside validity');\n  return report;\n}\n\n/// National marine declarations supplement other official alert products.\n/// Their absence alone never establishes a complete \"No alerts\" check.\nMap<String, dynamic> mergeNationalMarineAlerts(OfficialWeatherReport report,\n    Map<String, dynamic> other) {\n  final checks = Map<String, dynamic>.from(other['checked'] is Map ? other['checked'] as Map : {});\n  final previous = checks['bulletin:marine'];\n  final previousIssue = previous is Map ? DateTime.tryParse(previous['issued']?.toString() ?? '') : null;\n  if (previousIssue != null && previousIssue.isAfter(report.issuedAt)) return other;\n  final names = <String>[];\n  for (final type in ['Advisory', 'Warning']) {\n    final declared = report.marineNotice.split(RegExp(r'(?<=[.!?])\\s+')).any((sentence) =>\n      !RegExp(r'\\b(?:no|not|without|cancelled|canceled|discontinued|lifted)\\b',\n          caseSensitive: false).hasMatch(sentence) &&\n      RegExp('\\\\bsmall\\\\s+craft\\\\s+$type\\\\s+(?:remains?|is|continues?)\\\\s+'\n        r'(?:in\\s+(?:effect|force)|active)\\b', caseSensitive: false).hasMatch(sentence));\n    if (declared) {\n      names.add('Small Craft $type');\n    }\n  }\n  final sources = Map<String, dynamic>.from(other['alert_sources'] is Map ? other['alert_sources'] as Map : {});\n  final oldNational = previous is Map && previous['alerts'] is List ? previous['alerts'] as List : [];\n  final combined = <String>{\n    ...((other['alerts'] is List ? other['alerts'] as List : []).whereType<String>().where((name) =>\n      sources[name] != 'bulletin:marine' && !(sources[name] == null && oldNational.contains(name)))),\n    ...checks.entries.where((entry) => entry.key != 'bulletin:marine' && entry.value is Map &&\n      (entry.value as Map)['state'] == 'active' && (entry.value as Map)['cached'] != true)\n      .expand((entry) => ((entry.value as Map)['alerts'] is List\n          ? (entry.value as Map)['alerts'] as List : []).whereType<String>()), ...names};\n  final stamp = report.checkedAt!.toIso8601String();\n  checks['bulletin:marine'] = {'state': names.isEmpty ? 'inactive' : 'active',\n    'active': names.isNotEmpty, 'alerts': names, 'url': metOfficeBulletinUrl,\n    'issued': report.issuedAt.toIso8601String(), 'fresh_until': report.validUntil.toIso8601String(),\n    'bulletin_valid_until': report.validUntil.toIso8601String(), 'checked_at': stamp,\n    'reason': 'national_marine_declaration'};\n  final links = Map<String, dynamic>.from(other['links'] is Map ? other['links'] as Map : {});\n  for (final name in names) {sources[name] = 'bulletin:marine'; links[name] = metOfficeBulletinUrl;}\n  final otherStamp = DateTime.tryParse(other['checked_at']?.toString() ?? '');\n  final verified = checks.values.where((v) => v is Map && v['state'] != 'unknown' && v['cached'] != true).length;\n  return {...other, 'country_code': 'AG', 'alerts': combined.toList(),\n    'links': links, 'alert_sources': sources, 'checked': checks,\n    'status': other['status'] == 'ready' && other['checked'] is Map &&\n        (other['checked'] as Map).isNotEmpty ? 'ready' : 'partial',\n    'checked_at': otherStamp != null && otherStamp.isAfter(report.checkedAt!)\n        ? other['checked_at'] : stamp,\n    'coverage': {'sources_total': checks.length, 'sources_verified': verified,\n      'sources_unknown': checks.length - verified},\n  };\n}\n",
    "sha256": "8a369e805ed426275617b0a8644f5152633e5cad96979008110806ee363d1677"
  },
  {
    "path": "lib/official_alert_summary.dart",
    "backup_name": "official_alert_summary.dart",
    "content": "import 'package:flutter/material.dart';\n\n/// Actual official warning text and the current bulletin's marine declaration.\n/// Feed availability belongs in source details, not in the warning rows.\nclass OfficialAlertSummary extends StatelessWidget {\n  const OfficialAlertSummary({\n    super.key,\n    required this.warningStatus,\n    required this.hasActiveWarnings,\n    required this.marineNotice,\n  });\n\n  final String warningStatus;\n  final bool hasActiveWarnings;\n  final String marineNotice;\n\n  @override\n  Widget build(BuildContext context) {\n    final warnings = warningStatus.split(' \u00b7 ').first.trim();\n    final notice = marineNotice.trim();\n    return Column(\n      mainAxisSize: MainAxisSize.min,\n      crossAxisAlignment: CrossAxisAlignment.start,\n      children: [\n        if (hasActiveWarnings && warnings.isNotEmpty) ...[\n          Text.rich(\n            TextSpan(\n              children: [\n                const TextSpan(text: 'Alerts: '),\n                TextSpan(text: warnings),\n              ],\n            ),\n            style: TextStyle(\n              fontSize: 12,\n              height: 1.3,\n              color: Theme.of(context).colorScheme.error,\n              fontWeight: FontWeight.w600,\n            ),\n          ),\n          const SizedBox(height: 5),\n        ],\n        if (notice.isNotEmpty) ...[\n          Text(\n            'Marine: $notice',\n            style: TextStyle(\n              fontSize: 12,\n              height: 1.3,\n              color: Theme.of(context).colorScheme.error,\n            ),\n          ),\n          const SizedBox(height: 5),\n        ],\n      ],\n    );\n  }\n}\n",
    "sha256": "b89c1a24e9a8da968815a9833dbbcb5085aafc43f6391bf6ce67f784529363bc",
    "previous_sha256": [
      "b0a7f8b99a81d852dd58b7dd19f8ad2bea5e5606b91bc9e643aac9ddc69c4ab1"
    ]
  },
  {
    "path": "lib/official_weather_links.dart",
    "backup_name": "official_weather_links.dart",
    "content": "import 'package:flutter/material.dart';\n\nconst metOfficeBulletinUrl = 'https://www.antiguamet.com/Daily_FCast.html';\n\n/// Keep the daily bulletin reachable alongside every active alert product.\nFuture<String?> selectOfficialWeatherLink(\n  BuildContext context, {\n  required List<String> alerts,\n  required String Function(String alert) alertUrl,\n}) async {\n  if (alerts.isEmpty) return metOfficeBulletinUrl;\n  return showDialog<String>(\n    context: context,\n    builder: (dialogContext) => AlertDialog(\n      title: const Text('Official Weather'),\n      scrollable: true,\n      content: Column(\n        mainAxisSize: MainAxisSize.min,\n        children: [\n          ListTile(\n            title: const Text('Met Office bulletin'),\n            trailing: const Icon(Icons.open_in_new),\n            onTap: () => Navigator.pop(dialogContext, metOfficeBulletinUrl),\n          ),\n          for (final alert in alerts)\n            ListTile(\n              title: Text(alert),\n              trailing: const Icon(Icons.open_in_new),\n              onTap: () => Navigator.pop(dialogContext, alertUrl(alert)),\n            ),\n        ],\n      ),\n    ),\n  );\n}\n",
    "sha256": "15afa1707377734b35c11041e601b74ccb94c7939441e6c4838a8d018643f99c"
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
    $versions = @($definition)
    if ($null -ne $definition.PSObject.Properties['alternate_versions']) {
        $versions += @($definition.alternate_versions)
    }
    $matched = @($versions | Where-Object {
        $hash -eq $_.before_sha256 -or $hash -eq $_.after_sha256
    })
    if ($matched.Count -eq 0) {
        throw ($definition.path + ' differs from the reviewed project. No files changed. Please send the current app ZIP.')
    }
    $definition = $matched[0]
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
Write-Host 'Preparing SeaPoint Met Office opening refresh. Trips and settings are retained.'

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
            throw 'An embedded dashboard cleanup file failed verification. No files changed.'
        }
        if ($exists) {
            $oldText = $utf8.GetString($original).TrimStart([char]0xFEFF).Replace("`r`n", "`n")
            if ($oldText -eq $utf8.GetString($payload)) {
                $payload = $original
            } else {
                $previousHashes = @()
                if ($null -ne $definition.PSObject.Properties['previous_sha256']) {
                    $previousHashes = @($definition.previous_sha256)
                }
                if ($previousHashes -notcontains (Get-SeaPointHash ($utf8.GetBytes($oldText)))) {
                    throw ($definition.path + ' has other local changes. No files changed.')
                }
                $newline = [regex]::Match($utf8.GetString($original), "`r`n|`n|`r").Value
                if ($newline.Length -eq 0) { $newline = "`n" }
                $prefix = ''
                if ($original.Length -ge 3 -and $original[0] -eq 0xEF -and $original[1] -eq 0xBB -and $original[2] -eq 0xBF) {
                    $prefix = [string][char]0xFEFF
                }
                $payload = $utf8.GetBytes($prefix + $utf8.GetString($payload).Replace("`n", $newline))
            }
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
    Write-Host 'The SeaPoint Met Office opening refresh is already installed. Stop the app and click Run in Android Studio to load it on your phone.'

    return
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw 'A SeaPoint file changed while the update was being prepared. No files changed.'
    }
}

$backupDirectory = Join-Path $projectRoot ('.seapoint-backups/dashboard-cleanup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($backupDirectory)
foreach ($item in $items) {
    if (!$item.Exists) { continue }
    $backupPath = Join-Path $backupDirectory $item.BackupName
    [IO.File]::WriteAllBytes($backupPath, $item.Original)
    if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($backupPath))) -ne $item.OriginalHash) {
        throw "A dashboard cleanup update backup did not pass verification. No project files changed. Backups: $backupDirectory"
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
        throw "Dashboard cleanup failed and an original file could not be restored. Restore the backups: $backupDirectory. Original error: $installError. Restore errors: $($restoreErrors -join '; ')"
    }
    throw "Dashboard cleanup failed; the original files were restored. Backups: $backupDirectory. Original error: $installError"
}

Write-Host 'SeaPoint Met Office opening refresh installed.'
Write-Host ('Backups: ' + $backupDirectory)
Write-Host 'Run flutter analyze, then run SeaPoint on your connected Android phone.'

