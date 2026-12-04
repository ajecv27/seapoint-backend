from copy import deepcopy
from datetime import datetime, timedelta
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


if __name__ == '__main__': unittest.main()
