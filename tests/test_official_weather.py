from datetime import datetime, timedelta, timezone
from http.client import HTTPConnection
from http.server import ThreadingHTTPServer
from pathlib import Path
from io import BytesIO
import threading
import time
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError

from official_weather import OfficialWeatherService, SourceResponse, fetch_bulletin, parse_bulletin
import cloud_server

NOW = datetime(2026, 11, 30, 22, tzinfo=timezone.utc)
HTML = b'''<html><script>Synopsis: do not use scripts.</script>
Valid up to 8 pm tomorrow Tuesday 1st December 2026.
<table><tr><td>High</td><td>32<sup>o</sup>C 90<sup>o</sup>F</td></tr>
<tr><td>Low</td><td>23<sup>o</sup>C 73<sup>o</sup>F</td></tr></table>
<p><b>Synopsis:</b> Moist air supports brief passing showers</p>
<p><b>Weather tonight:</b> Partly cloudy with passing showers.</p>
<p><b>Weather tomorrow:</b> Partly cloudy.</p>
<p><b>Winds:</b> East at 19 to 28 km/h.</p>
<p><b>Seas:</b> 1.2 to 2.1 metres or 4 to 7 feet. Small craft operators should exercise caution.</p>
<p>Rainfall to date for the month of December: 72.3 mm.</p>
<p>Sunrise tomorrow: 6:20 am.</p>
Forecast issued at 4:04 PM,AST on 30/11/2026</html>'''


def complete(service):
    service.snapshot()
    assert service._done.wait(2)
    return service.snapshot()


class BulletinParsingTests(unittest.TestCase):
    def test_source_times_temperatures_and_complete_synopsis(self):
        result = parse_bulletin(HTML)
        self.assertEqual(result['issued_at'], '2026-11-30T20:04:00+00:00')
        self.assertEqual(result['valid_until'], '2026-12-02T00:00:00+00:00')
        self.assertEqual((result['high_c'],result['low_c']),(32,23))
        self.assertEqual(result['synopsis'],'Moist air supports brief passing showers.')
        self.assertNotIn('scripts',result['synopsis'])

    def test_caution_is_preserved_without_becoming_a_formal_alert(self):
        result=parse_bulletin(HTML)
        self.assertEqual(result['marine_notice'],'Small craft operators should exercise caution.')
        self.assertNotIn('Rainfall',result['seas'])
        self.assertNotIn('alerts',result)

    def test_missing_bad_or_overlarge_source_cannot_become_fresh_weather(self):
        for body in [b'<html>No bulletin</html>', HTML.replace(b'4:04 PM',b'14:04 PM'),
                     HTML.replace(b'32<sup>',b'99<sup>'), HTML.replace(b'December',b'Unknown'),
                     b'x'*524289]:
            with self.assertRaises(ValueError):parse_bulletin(body)

    def test_local_bot_and_explicit_utc_issue_times(self):
        self.assertEqual(parse_bulletin(HTML.replace(b',AST',b',BOT'))['issued_at'],'2026-11-30T20:04:00+00:00')
        self.assertEqual(parse_bulletin(HTML.replace(b'4:04 PM,AST',b'8:04 PM,UTC'))['issued_at'],'2026-11-30T20:04:00+00:00')

    def test_time_window_must_follow_issue_and_stay_bounded(self):
        for body in [HTML.replace(b'1st December',b'29th November'),HTML.replace(b'1st December',b'4th December')]:
            with self.assertRaises(ValueError):parse_bulletin(body)


class WeatherCacheTests(unittest.TestCase):
    def service(self, fetcher=None, current=None, **kwargs):
        current=current or [NOW]
        return OfficialWeatherService(fetcher=fetcher or (lambda *args:SourceResponse(HTML)),clock=lambda:current[0],**kwargs)

    def test_initial_snapshot_returns_before_slow_source_and_singleflights(self):
        gate=threading.Event();calls=[]
        def slow(*args):
            calls.append(1);gate.wait(2);return SourceResponse(HTML)
        service=self.service(slow)
        try:
            begin=time.monotonic()
            for _ in range(10):self.assertEqual(service.snapshot()['status'],'loading')
            self.assertLess(time.monotonic()-begin,.2)
        finally:gate.set()
        self.assertTrue(service._done.wait(2))
        self.assertEqual(len(calls),1)
        self.assertEqual(service.snapshot()['status'],'ready')

    def test_cache_does_not_rewrite_issue_or_source_check_times(self):
        current=[NOW];service=self.service(current=current, cache_seconds=300)
        first=complete(service);current[0]+=timedelta(minutes=2)
        second=service.snapshot()
        self.assertEqual(first['checked_at'],second['checked_at'])
        self.assertEqual(first['forecast']['issued_at'],second['forecast']['issued_at'])
        self.assertEqual(second['age_seconds'],120)
        self.assertGreater(second['source_age_seconds'],120)
        second['forecast']['synopsis']='mutation'
        self.assertNotEqual(service.snapshot()['forecast']['synopsis'],'mutation')

    def test_conditional_revalidation_retains_original_body_retrieval_and_issue(self):
        current=[NOW];calls=[]
        def fetch(etag,modified):
            calls.append((etag,modified))
            return SourceResponse(HTML,'test-etag','source-modified') if len(calls)==1 else SourceResponse(not_modified=True)
        service=self.service(fetch,current=current)
        first=complete(service);current[0]+=timedelta(minutes=6)
        second=complete(service)
        self.assertEqual(calls[1],('test-etag','source-modified'))
        self.assertEqual(first['fetched_at'],second['fetched_at'])
        self.assertNotEqual(first['checked_at'],second['checked_at'])
        self.assertEqual(first['forecast']['issued_at'],second['forecast']['issued_at'])

    def test_offline_valid_cache_stays_available_with_honest_age_and_retry_backoff(self):
        current=[NOW];calls=[]
        def fetch(*args):
            calls.append(1)
            if len(calls)>1:raise OSError('offline')
            return SourceResponse(HTML)
        service=self.service(fetch,current=current)
        first=complete(service);current[0]+=timedelta(minutes=6)
        second=complete(service)
        self.assertEqual(second['status'],'stale')
        self.assertTrue(second['is_current'])
        self.assertEqual(second['checked_at'],first['checked_at'])
        self.assertEqual(second['forecast'],first['forecast'])
        for _ in range(5):service.snapshot()
        self.assertEqual(len(calls),2)
        self.assertEqual(service.bulletin()[0],HTML)

    def test_expired_cache_is_never_returned_as_a_current_bulletin(self):
        current=[NOW];service=self.service(current=current)
        complete(service);current[0]=datetime(2026,12,2,0,1,tzinfo=timezone.utc)
        result=complete(service)
        self.assertFalse(result['is_current'])
        self.assertEqual(result['status'],'unavailable')
        self.assertIsNone(service.bulletin()[0])

    def test_validity_boundary_triggers_refresh_before_normal_cache_ttl(self):
        current=[datetime(2026,12,1,23,59,tzinfo=timezone.utc)];calls=[]
        def fetch(*args):calls.append(1);return SourceResponse(HTML)
        service=self.service(fetch,current=current)
        complete(service);current[0]+=timedelta(minutes=2)
        complete(service)
        self.assertEqual(len(calls),2)

    def test_future_and_expired_or_invalid_bulletins_cannot_replace_valid_cache(self):
        current=[NOW];bodies=[HTML]
        service=self.service(lambda *args:SourceResponse(bodies[0]),current=current)
        first=complete(service)
        for body in [HTML.replace(b'on 30/11/2026',b'on 01/12/2026'),b'broken']:
            bodies[0]=body;current[0]+=timedelta(minutes=6)
            result=complete(service)
            self.assertEqual(result['forecast'],first['forecast'])
            self.assertEqual(result['fetched_at'],first['fetched_at'])

    def test_source_failure_reason_is_bounded_and_cleared_after_recovery(self):
        current=[NOW];failures=[HTTPError('https://source.invalid/private',503,
            'provider response must not be exposed',{},None)]
        def source(*args):
            if failures:raise failures.pop()
            return SourceResponse(HTML)
        service=self.service(source,current=current)
        failed=complete(service)
        self.assertEqual(failed['error_reason'],'source_http_503')
        self.assertIsNone(failed['checked_at'])
        self.assertNotIn('private',str(failed))
        current[0]+=timedelta(seconds=16)
        recovered=complete(service)
        self.assertIsNone(recovered['error_reason'])
        self.assertEqual(recovered['forecast']['issued_at'],'2026-11-30T20:04:00+00:00')

    def test_invalid_source_reason_distinguishes_dates_from_transport(self):
        cases=[(b'<html>No bulletin</html>','bulletin_times_unreadable'),
            (HTML.replace(b'on 30/11/2026',b'on 01/12/2026'),'bulletin_outside_validity')]
        for body,reason in cases:
            with self.subTest(reason=reason):
                service=self.service(lambda *args:SourceResponse(body))
                result=complete(service)
                self.assertEqual(result['error_reason'],reason)
                self.assertFalse(result['is_current'])
                self.assertIsNone(result['checked_at'])
            self.assertTrue(result['stale'])

    def test_no_cache_source_failure_does_not_claim_no_alerts_or_fresh_forecast(self):
        def fail(*args):raise OSError('offline')
        result=complete(self.service(fail))
        self.assertEqual(result['status'],'unavailable')
        self.assertIsNone(result['forecast'])
        self.assertFalse(result['is_current'])
        self.assertNotIn('alerts',result)

    def test_an_older_valid_source_response_cannot_replace_a_newer_issue(self):
        current=[NOW];bodies=[HTML]
        service=self.service(lambda *args:SourceResponse(bodies[0]),current=current)
        first=complete(service)
        bodies[0]=HTML.replace(b'4:04 PM',b'3:04 PM')
        current[0]+=timedelta(minutes=2)
        result=complete(service)
        self.assertEqual(result['forecast'],first['forecast'])
        self.assertEqual(result['checked_at'],first['checked_at'])
        self.assertEqual(result['fetched_at'],first['fetched_at'])
        self.assertEqual(service.bulletin()[0],HTML)
        self.assertTrue(result['stale'])

    def test_server_polling_detects_a_new_issue_and_recovers_without_dashboard_requests(self):
        current=[NOW];calls=[];initial=threading.Event();second=threading.Event();recovered=threading.Event()
        newer=HTML.replace(b'4:04 PM',b'5:04 PM').replace(b'32<sup>',b'31<sup>')
        def source(*args):
            calls.append(1)
            if len(calls)==2:
                second.set();raise OSError('temporary source outage')
            if len(calls)>2:
                recovered.set();return SourceResponse(newer)
            initial.set();return SourceResponse(HTML)
        service=self.service(source,current=current)
        service.start_polling(interval_seconds=.005)
        service.start_polling(interval_seconds=.005)
        try:
            self.assertTrue(initial.wait(2));self.assertTrue(service._done.wait(2))
            current[0]+=timedelta(seconds=61)
            self.assertTrue(second.wait(2));self.assertTrue(service._done.wait(2))
            current[0]+=timedelta(seconds=16)
            self.assertTrue(recovered.wait(2));self.assertTrue(service._done.wait(2))
            self.assertEqual(service._forecast['issued_at'],'2026-11-30T21:04:00+00:00')
            self.assertEqual(service._forecast['high_c'],31)
            self.assertEqual(len(calls),3)
        finally:
            service.close()
        self.assertFalse(service._poller.is_alive())


class SourceRecoveryTests(unittest.TestCase):
    def test_transport_failures_recover_in_one_fetch_and_bypass_shared_caches(self):
        body=BytesIO(HTML);body.headers={'ETag':'new-source'}
        failures=[TimeoutError('source slow'),HTTPError('source',502,'gateway',{},None),body]
        with patch('official_weather.urlopen',side_effect=failures) as fetch, \
             patch('official_weather.time.sleep') as pause, \
             patch('official_weather.time.time_ns',side_effect=[101,102,103]):
            result=fetch_bulletin('old-source','old-date')
        self.assertEqual(result.body,HTML)
        self.assertEqual(result.etag,'new-source')
        self.assertEqual([c.args[0] for c in pause.call_args_list],[1,2])
        self.assertEqual(len(fetch.call_args_list),3)
        for i,call in enumerate(fetch.call_args_list):
            request=call.args[0]
            self.assertTrue(request.full_url.endswith('seapoint_check='+str(101+i)))
            self.assertEqual(request.get_header('Cache-control'),'no-cache')
            self.assertEqual(request.get_header('If-none-match'),'old-source')
            self.assertEqual(call.kwargs['timeout'],8)
        self.assertEqual(parse_bulletin(result.body)['issued_at'],'2026-11-30T20:04:00+00:00')

    def test_recovery_stops_after_three_failures_and_does_not_retry_a_missing_page(self):
        for error,count in [(URLError('offline'),3),(HTTPError('source',404,'missing',{},None),1)]:
            with patch('official_weather.urlopen',side_effect=error) as fetch, \
                 patch('official_weather.time.sleep'):
                with self.assertRaises(type(error)):fetch_bulletin()
                self.assertEqual(fetch.call_count,count)


class OfficialWeatherHTTPTests(unittest.TestCase):
    def test_new_endpoint_is_fast_and_old_bulletin_contract_still_returns_html(self):
        service=OfficialWeatherService(fetcher=lambda *args:SourceResponse(HTML),clock=lambda:NOW)
        complete(service)
        with patch.object(cloud_server,'OFFICIAL_WEATHER',service):
            server=ThreadingHTTPServer(('127.0.0.1',0),cloud_server.Handler)
            thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
            try:
                for path in ['/official-weather','/bulletin']:
                    connection=HTTPConnection('127.0.0.1',server.server_port,timeout=2)
                    connection.request('GET',path);response=connection.getresponse();body=response.read()
                    self.assertEqual(response.status,200)
                    self.assertEqual(response.getheader('Cache-Control'),'no-store')
                    if path=='/bulletin':self.assertEqual(body,HTML)
                    else:self.assertIn(b'official-weather-v1',body)
                    connection.close()
            finally:server.shutdown();server.server_close();thread.join(2)

    def test_loading_and_unavailable_http_never_return_a_successful_forecast(self):
        gate=threading.Event()
        def slow(*args):gate.wait(2);raise OSError('offline')
        service=OfficialWeatherService(fetcher=slow,clock=lambda:NOW)
        with patch.object(cloud_server,'OFFICIAL_WEATHER',service):
            server=ThreadingHTTPServer(('127.0.0.1',0),cloud_server.Handler)
            thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
            try:
                for expected in [202,503]:
                    connection=HTTPConnection('127.0.0.1',server.server_port,timeout=2)
                    connection.request('GET','/official-weather');response=connection.getresponse();response.read()
                    self.assertEqual(response.status,expected);connection.close()
                    gate.set();self.assertTrue(service._done.wait(2))
            finally:gate.set();server.shutdown();server.server_close();thread.join(2)
