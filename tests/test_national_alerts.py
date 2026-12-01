from copy import deepcopy
from datetime import timedelta
import threading
import unittest

from official_alerts import OfficialAlertService, MARINE_PRODUCTS, parse_national_marine
from official_weather import OfficialWeatherService, SourceResponse
from cap_alerts import load_cap_alerts
from test_cap_alerts import NOW, fake_fetch, marine, legacy_none
from test_official_weather import HTML, NOW as WEATHER_NOW, complete


def report(seas='1.6 to 2.4m or 6 to 8 feet. A small craft advisory remains in effect.'):
    return {'source_url':'https://www.antiguamet.com/Daily_FCast.html',
            'status':'ready','stale':False,'checked_at':NOW.isoformat(),
            'forecast':{'issued_at':(NOW-timedelta(hours=1)).isoformat(),
                        'valid_until':(NOW+timedelta(hours=12)).isoformat(),'seas':seas}}


class NationalMarineTests(unittest.TestCase):
    def test_each_formal_product_can_be_declared_in_current_national_bulletin(self):
        for name in MARINE_PRODUCTS:
            for verb in ['remains in effect','is in effect','continues in effect','has been issued']:
                result=parse_national_marine(report(f'{name} {verb}.'),NOW)
                self.assertEqual(result['state'],'active')
                self.assertEqual(result['alerts'],[name])
                self.assertEqual(result['url'],'https://www.antiguamet.com/Daily_FCast.html')
                self.assertNotIn('expires',result)  # forecast validity is not product expiry

    def test_caution_does_not_become_an_advisory(self):
        result=parse_national_marine(report('Small craft operators should exercise caution.'),NOW)
        self.assertEqual(result['state'],'inactive')
        self.assertEqual(result['alerts'],[])

    def test_invalid_expired_future_missing_and_foreign_bulletins_are_unknown(self):
        expired=report();expired['forecast']['valid_until']=NOW.isoformat()
        future=report();future['forecast']['issued_at']=(NOW+timedelta(hours=1)).isoformat()
        foreign=report();foreign['source_url']='https://example.com'
        for source in [None,{},expired,future,foreign,report('')]:
            self.assertEqual(parse_national_marine(source,NOW)['state'],'unknown')

    def test_negated_conditional_and_ambiguous_declarations_do_not_become_active(self):
        for text in ['No small craft advisory is in effect.',
                     'A small craft advisory is not in effect.',
                     'The small craft advisory has been discontinued.']:
            self.assertEqual(parse_national_marine(report(text),NOW)['state'],'inactive')
        for text in ['If a small craft advisory is in effect, use caution.',
                     'Small craft advisory information follows.']:
            self.assertEqual(parse_national_marine(report(text),NOW)['state'],'unknown')

    def test_saved_valid_declaration_preserves_original_check_clock(self):
        source=report();source['stale']=True;source['checked_at']=(NOW-timedelta(hours=2)).isoformat()
        result=parse_national_marine(source,NOW)
        self.assertEqual(result['alerts'],['Small Craft Advisory'])
        self.assertTrue(result['cached'])
        self.assertEqual(result['checked_at'],source['checked_at'])
        source['forecast']['seas']='Small craft operators should exercise caution.'
        self.assertEqual(parse_national_marine(source,NOW)['state'],'unknown')


class NationalAggregationTests(unittest.TestCase):
    def service(self,national=None,clock=None,marine_loader=None):
        return OfficialAlertService(marine_loader=marine_loader or marine,
            fetcher=legacy_none,clock=clock or (lambda:NOW),
            cap_loader=lambda now:load_cap_alerts(fake_fetch(),now),
            national_loader=national or report)

    def test_national_advisory_wins_over_empty_cap_and_expired_pdf(self):
        result=self.service().snapshot()
        self.assertEqual(result['status'],'ready')
        self.assertEqual(result['alerts'],['Small Craft Advisory'])
        self.assertEqual(result['links']['Small Craft Advisory'],'https://www.antiguamet.com/Daily_FCast.html')
        self.assertEqual(result['alert_sources']['Small Craft Advisory'],'bulletin:marine')

    def test_no_alerts_requires_readable_current_national_marine_section(self):
        result=self.service(national=lambda:report('Small craft operators should exercise caution.')).snapshot()
        self.assertEqual(result['status'],'ready')
        self.assertEqual(result['alerts'],[])
        result=self.service(national=lambda:{}).snapshot()
        self.assertEqual(result['status'],'partial')

    def test_current_specific_pdf_is_not_duplicated_by_national_notice(self):
        def active_marine():
            values=marine();values['Small Craft Advisory'].update(active=True,reason='active',
                locations=['Antigua','Barbuda'],expires=(NOW+timedelta(hours=3)).isoformat())
            return values
        result=self.service(marine_loader=active_marine).snapshot()
        self.assertEqual(result['alerts'],['Small Craft Advisory — Antigua and Barbuda'])

    def test_forecast_expiry_cannot_be_mistaken_for_end_of_advisory(self):
        clock=[NOW];source=report();source['forecast']['valid_until']=(NOW+timedelta(seconds=30)).isoformat()
        service=self.service(national=lambda:deepcopy(source),clock=lambda:clock[0])
        self.assertEqual(service.snapshot()['alerts'],['Small Craft Advisory'])
        clock[0]+=timedelta(seconds=31)
        self.assertEqual(service.snapshot()['status'],'partial')

    def test_national_outage_keeps_unexpired_observation_without_resetting_clock(self):
        clock=[NOW];calls=[]
        def national():
            calls.append(1)
            if len(calls)>1:raise OSError('source unavailable')
            return report()
        service=self.service(national=national,clock=lambda:clock[0]);first=service.snapshot()
        clock[0]+=timedelta(minutes=6);second=service.snapshot()
        self.assertEqual(second['alerts'],first['alerts'])
        self.assertEqual(second['status'],'partial')
        self.assertTrue(second['checked']['bulletin:marine']['cached'])
        self.assertEqual(second['checked']['bulletin:marine']['checked_at'],first['checked_at'])

    def test_revalidation_wait_observes_new_advisory_instead_of_old_cached_caution(self):
        clock=[WEATHER_NOW];gate=threading.Event();started=threading.Event();calls=[]
        def fetch(*args):
            calls.append(1)
            if len(calls)==1:return SourceResponse(HTML)
            started.set();gate.wait(2)
            return SourceResponse(HTML.replace(b'Small craft operators should exercise caution.',
                                              b'A small craft advisory remains in effect.'))
        service=OfficialWeatherService(fetcher=fetch,clock=lambda:clock[0])
        self.assertNotIn('advisory',complete(service)['forecast']['seas'])
        clock[0]+=timedelta(minutes=6)
        service.snapshot();self.assertTrue(started.wait(1))
        timer=threading.Timer(.02,gate.set);timer.start()
        try:
            _,updated=service.bulletin(wait_for_refresh=True)
            result=parse_national_marine(updated,clock[0])
            self.assertEqual(result['alerts'],['Small Craft Advisory'])
            self.assertFalse(result.get('cached',False))
        finally:gate.set();timer.join()


if __name__ == '__main__':unittest.main()
