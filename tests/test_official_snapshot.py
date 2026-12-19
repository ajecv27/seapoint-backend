from copy import deepcopy
from contextlib import redirect_stderr
from datetime import datetime, timedelta
from io import StringIO
import json
import unittest
from unittest.mock import patch

from official_snapshot import build_snapshot, collect
from official_weather import OfficialWeatherService, SourceResponse
from test_official_weather import HTML, NOW, complete


class SnapshotTests(unittest.TestCase):
    def payloads(self):
        weather = complete(OfficialWeatherService(fetcher=lambda *args: SourceResponse(HTML), clock=lambda: NOW))
        alerts = {'alerts': [], 'status': 'ready', 'checked_at': NOW.isoformat(),
            'checked': {'test': {'state': 'inactive', 'checked_at': NOW.isoformat()}},
            'links': {}}
        return weather, alerts

    def test_publication_keeps_every_original_source_clock_and_country(self):
        weather, alerts = self.payloads()
        before = deepcopy((weather, alerts))
        result = build_snapshot('AG', weather, alerts, NOW)
        self.assertEqual((weather, alerts), before)
        self.assertEqual(result['country_code'], 'AG')
        self.assertEqual(result['weather']['country_code'], 'AG')
        self.assertEqual(result['alerts']['country_code'], 'AG')
        self.assertEqual(result['weather']['forecast'], weather['forecast'])
        self.assertEqual(result['weather']['checked_at'], weather['checked_at'])
        self.assertEqual(result['alerts']['checked'], alerts['checked'])

    def test_other_country_stale_expired_future_and_missing_sources_are_rejected(self):
        weather, alerts = self.payloads()
        for country in ['BB', 'US', '', '../AG']:
            with self.assertRaises(ValueError): build_snapshot(country, weather, alerts, NOW)
        for mutation in [dict(stale=True), dict(source_url='https://example.com'), dict(is_current=False)]:
            with self.assertRaises(ValueError): build_snapshot('AG', {**weather, **mutation}, alerts, NOW)
        for point in [NOW-timedelta(days=2), NOW+timedelta(days=2)]:
            with self.assertRaises(ValueError): build_snapshot('AG', weather, alerts, point)
        with self.assertRaises(ValueError): build_snapshot('AG', weather, {'alerts': [], 'checked': {}}, NOW)

    def test_collect_uses_one_captured_bulletin_for_weather_and_marine_alerts(self):
        weather, alerts = self.payloads()
        class Weather:
            def bulletin(self, **kwargs):
                if kwargs != {'wait_seconds':32,'wait_for_refresh':True}:
                    raise AssertionError('Cold publication must wait for bounded source retries')
                return HTML, weather
        class Alerts:
            def __init__(self, **kwargs):
                self.national = kwargs['national_loader']
                self._snapshot = None
                self._cached_at = None
            def snapshot(self):
                self.asserted = self.national() is weather
                if not self.asserted: raise AssertionError('Not one bulletin')
                if self._snapshot is not None and self._cached_at is None:
                    raise AssertionError('Prior snapshot must not look freshly cached')
                return alerts
        class Clock(datetime):
            @classmethod
            def now(cls, tz=None): return NOW
        prior = build_snapshot('AG', weather, alerts, NOW)
        with patch('official_weather.OfficialWeatherService', Weather), \
             patch('official_alerts.OfficialAlertService', Alerts), \
             patch('official_snapshot.datetime', Clock):
            self.assertEqual(collect('AG', prior)['weather']['forecast'], weather['forecast'])

    def test_collect_recovers_from_an_invalid_source_page_without_changing_source_times(self):
        weather, alerts = self.payloads()
        prior = build_snapshot('AG', weather, alerts, NOW)
        before = deepcopy(prior)
        # Bind each response independently: the first public page is invalid,
        # the second is the real bulletin with its original issue and expiry.
        services = [OfficialWeatherService(fetcher=lambda *args:SourceResponse(b'incomplete'),clock=lambda:NOW),
                    OfficialWeatherService(fetcher=lambda *args:SourceResponse(HTML),clock=lambda:NOW)]
        class Clock(datetime):
            @classmethod
            def now(cls, tz=None):return NOW
        log=StringIO()
        with patch('official_weather.OfficialWeatherService',side_effect=services) as factory, \
             patch('official_alerts.OfficialAlertService') as alert_service, \
             patch('official_snapshot.datetime',Clock), \
             patch('official_snapshot.time.sleep') as pause, redirect_stderr(log):
            alert_service.return_value.snapshot.return_value=alerts
            result=collect('AG',prior)
        self.assertEqual(factory.call_count,2)
        pause.assert_called_once_with(5)
        self.assertEqual(json.loads(log.getvalue())['reason'],'bulletin_times_unreadable')
        self.assertEqual(result['weather']['forecast'],weather['forecast'])
        self.assertEqual(result['weather']['checked_at'],NOW.isoformat())
        self.assertEqual(prior,before)
        alert_service.assert_called_once()

    def test_collect_stops_after_three_invalid_checks_without_publishing_or_reading_alerts(self):
        weather, alerts = self.payloads()
        prior=build_snapshot('AG',weather,alerts,NOW)
        before=deepcopy(prior)
        for body in [b'incomplete',HTML.replace(b'on 30/11/2026',b'on 01/12/2026')]:
            with self.subTest(body=body[:10]):
                services=[OfficialWeatherService(fetcher=lambda *args:SourceResponse(body),
                    clock=lambda:NOW) for _ in range(3)]
                log=StringIO()
                with patch('official_weather.OfficialWeatherService',side_effect=services) as factory, \
                     patch('official_alerts.OfficialAlertService') as alert_service, \
                     patch('official_snapshot.time.sleep') as pause, redirect_stderr(log):
                    with self.assertRaisesRegex(ValueError,'could not be checked'):
                        collect('AG',prior)
                self.assertEqual(factory.call_count,3)
                self.assertEqual(pause.call_count,2)
                entries=[json.loads(line) for line in log.getvalue().splitlines()]
                self.assertEqual([entry['attempt'] for entry in entries],[1,2,3])
                self.assertEqual(entries[-1]['status'],'failed')
                alert_service.assert_not_called()
                self.assertEqual(prior,before)

    def test_retry_does_not_bypass_a_newer_published_bulletin(self):
        weather, alerts=self.payloads()
        prior=build_snapshot('AG',weather,alerts,NOW)
        prior['weather']['forecast']['issued_at']='2026-11-30T21:00:00+00:00'
        service=OfficialWeatherService(fetcher=lambda *args:SourceResponse(HTML),clock=lambda:NOW)
        with patch('official_weather.OfficialWeatherService',return_value=service) as factory, \
             patch('official_snapshot.time.sleep') as pause:
            with self.assertRaisesRegex(ValueError,'cannot move back'):
                collect('AG',prior)
        factory.assert_called_once()
        pause.assert_not_called()


if __name__ == '__main__': unittest.main()
