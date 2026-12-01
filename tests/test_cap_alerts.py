from datetime import datetime, timedelta, timezone
import unittest
from xml.sax.saxutils import escape

from cap_alerts import CAP, FEEDS, load_cap_alerts, parse_feed, parse_message
from official_alerts import MARINE_PRODUCTS, SOURCES, OfficialAlertService

NOW = datetime(2026, 12, 1, 16, tzinfo=timezone.utc)
URL = 'https://atg-secondary.capews.com/capews/public/cap/example'


def feed(links=(), updated=NOW, extra=''):
    entries = ''.join('<entry><id>' + escape(link) + '</id><link type="application/cap+xml" href="' + escape(link) + '" /></entry>' for link in links)
    return ('<feed xmlns="http://www.w3.org/2005/Atom"><title>Active Alerts issued by CAP.CAP</title>'
            '<id>' + escape(FEEDS[1]) + '</id><updated>' + updated.isoformat() + '</updated>' + entries + extra + '</feed>')


def message(identifier='one', event='Hurricane Warning', sent=NOW-timedelta(hours=1),
            expires=NOW+timedelta(hours=5), effective=None, kind='Alert', refs='',
            status='Actual', scope='Public', sender='ABMS_Met_Office', area='Antigua and Barbuda', extra=''):
    info = '' if kind in {'Cancel', 'Ack', 'Error'} else ('<info><language>en-US</language><category>Met</category><event>' + escape(event) + '</event>'
        '<effective>' + (effective or sent).isoformat() + '</effective>' +
        ('<expires>' + expires.isoformat() + '</expires>' if expires else '') +
        '<area><areaDesc>' + escape(area) + '</areaDesc></area>' + extra + '</info>')
    return ('<alert xmlns="urn:oasis:names:tc:emergency:cap:1.2"><identifier>' + identifier + '</identifier><sender>' + sender + '</sender>'
        '<sent>' + sent.isoformat() + '</sent><status>' + status + '</status><msgType>' + kind + '</msgType><scope>' + scope + '</scope>'
        '<references>' + escape(refs) + '</references>' + info + '</alert>')


def fake_fetch(documents=None, body=None):
    documents = documents or {}
    def fetch(url):
        if url == FEEDS[0]: raise OSError('primary down')
        if url == FEEDS[1]: return body if body is not None else feed(documents)
        return documents[url]
    return fetch


def marine():
    return {name: dict(active=False, reason='expired', url=url) for name, url in MARINE_PRODUCTS.items()}


def statement(body, header='11:00 AM ECT TUE, DEC 1, 2026'):
    return f'<p>ANTIGUA AND BARBUDA METEOROLOGICAL SERVICES</p><p>{header}</p><p>{body}</p>'


def legacy_none(_):
    return statement('NO WATCHES OR WARNINGS ARE IN EFFECT FOR ANTIGUA AND BARBUDA.')


def legacy_archives(_):
    return statement('A HURRICANE WARNING IS IN EFFECT FOR ANTIGUA AND BARBUDA.', '11:00 AM ECT THU, OCT 9, 2025')


class CapParserTests(unittest.TestCase):
    def test_current_empty_active_feed_is_verified_with_backup(self):
        result = load_cap_alerts(fake_fetch(), NOW)
        self.assertEqual(result['cap:feed']['state'], 'inactive')
        self.assertEqual(result['cap:feed']['url'], FEEDS[1])
        self.assertEqual(result['cap:feed']['entry_count'], 0)
        self.assertIn(FEEDS[0], result['cap:feed']['endpoint_errors'])

    def test_stale_future_bad_identity_and_paginated_feeds_cannot_clear_alerts(self):
        for body in [feed(updated=NOW-timedelta(minutes=10)), feed(updated=NOW+timedelta(minutes=2)),
                     feed().replace(FEEDS[1], 'https://example.com'), feed(extra='<link rel="next" href="next"/>'),
                     '<html>No active alerts</html>', '<!DOCTYPE feed [<!ENTITY x "bad">]>' + feed()]:
            with self.subTest(body=body[:70]):
                self.assertEqual(load_cap_alerts(fake_fetch(body=body), NOW)['cap:feed']['state'], 'unknown')

    def test_feed_generated_during_request_is_not_rejected_as_future(self):
        result = load_cap_alerts(fake_fetch(body=feed(updated=NOW+timedelta(seconds=1))), NOW)
        self.assertEqual(result['cap:feed']['state'], 'inactive')

    def test_entry_cannot_fetch_a_foreign_host_or_private_endpoint(self):
        for url in ['http://atg-secondary.capews.com/capews/public/cap/a', 'https://example.com/a',
                    'https://atg-secondary.capews.com/capews/admin/a', 'https://user@atg-secondary.capews.com/capews/public/cap/a']:
            with self.assertRaises(ValueError): parse_feed(feed([url]), FEEDS[1], NOW)

    def test_actual_local_warning_has_correct_title_validity_and_public_link(self):
        result = load_cap_alerts(fake_fetch({URL: message()}), NOW)
        alerts = [check for check in result.values() if check['state'] == 'active']
        self.assertEqual(alerts[0]['alerts'], ['Hurricane Warning — Antigua and Barbuda'])
        self.assertIn('/alert/view/', alerts[0]['url'])
        self.assertEqual(alerts[0]['expires'], (NOW+timedelta(hours=5)).isoformat())

    def test_marine_tropical_flood_and_other_met_alert_types_are_retained(self):
        for event in ['Small Craft Warning', 'Small Craft Advisory', 'Tropical Storm Watch',
                      'Hurricane Warning', 'Flash Flood Warning', 'High Surf Advisory', 'Air Quality Advisory']:
            result = load_cap_alerts(fake_fetch({URL: message(event=event)}), NOW)
            self.assertIn(event + ' — Antigua and Barbuda', [name for check in result.values() for name in check['alerts']])

    def test_test_private_and_non_met_messages_are_never_real_weather_alerts(self):
        for options in [dict(status='Test'), dict(status='Exercise'), dict(scope='Private'), dict(sender='Another_Agency')]:
            result = load_cap_alerts(fake_fetch({URL: message(**options)}), NOW)
            self.assertFalse([name for check in result.values() for name in check['alerts']])

    def test_foreign_scope_cannot_borrow_issuer_name_and_unreadable_scope_is_unknown(self):
        result = load_cap_alerts(fake_fetch({URL: message(area='Barbados')}), NOW)
        self.assertFalse([name for check in result.values() for name in check['alerts']])
        result = load_cap_alerts(fake_fetch({URL: message(area='Unreadable zone')}), NOW)
        self.assertTrue(any(check['state'] == 'unknown' for check in result.values()))

    def test_an_excluded_island_is_not_added_to_warning_scope(self):
        result=load_cap_alerts(fake_fetch({URL: message(area='Antigua and Barbuda except Antigua')}),NOW)
        self.assertEqual([name for check in result.values() for name in check['alerts']], ['Hurricane Warning — Barbuda'])

    def test_expired_future_and_onset_times(self):
        expired = message(sent=NOW-timedelta(hours=3), expires=NOW-timedelta(hours=1))
        result = load_cap_alerts(fake_fetch({URL: expired}), NOW)
        self.assertTrue(any(check['reason'] == 'expired' for check in result.values()))
        future = load_cap_alerts(fake_fetch({URL: message(sent=NOW+timedelta(minutes=1))}), NOW)
        self.assertTrue(any(check['state'] == 'unknown' for check in future.values()))
        effective = load_cap_alerts(fake_fetch({URL: message(effective=NOW+timedelta(hours=1))}), NOW)
        self.assertTrue(any(check['reason'] == 'not_started' for check in effective.values()))
        onset = load_cap_alerts(fake_fetch({URL: message(extra='<onset>2026-12-02T16:00:00Z</onset>')}), NOW)
        self.assertTrue(any(check['state'] == 'active' for check in onset.values()))

    def test_matching_cancellation_and_update_remove_only_their_referenced_message(self):
        original = message()
        old_sent = (NOW-timedelta(hours=1)).isoformat()
        ref = 'ABMS_Met_Office,one,' + old_sent
        for kind in ['Cancel', 'Update']:
            documents = {URL: original, URL+'2': message(identifier='two', kind=kind, refs=ref,
                sent=NOW-timedelta(minutes=5), event='Tropical Storm Warning')}
            result = load_cap_alerts(fake_fetch(documents), NOW)
            names = [name for check in result.values() for name in check['alerts']]
            self.assertEqual(names, [] if kind == 'Cancel' else ['Tropical Storm Warning — Antigua and Barbuda'])
        result = load_cap_alerts(fake_fetch({URL: original, URL+'2': message(identifier='two',kind='Cancel',refs='Other,one,'+old_sent)}),NOW)
        self.assertTrue(any(check['state'] == 'active' for check in result.values()))

    def test_missing_bad_or_unreadable_message_keeps_coverage_unknown(self):
        for body in ['<html>error</html>', message(kind='Cancel'), message().replace('2026-12-01T15:00:00+00:00', 'bad clock')]:
            result = load_cap_alerts(fake_fetch({URL: body}), NOW)
            self.assertTrue(any(check['state'] == 'unknown' for check in result.values()))

    def test_divergent_mirror_entries_are_merged_instead_of_losing_a_warning(self):
        a = URL.replace('secondary', 'primary')
        b = URL + '2'
        feeds = {FEEDS[0]: feed([a]).replace(escape(FEEDS[1]), escape(FEEDS[0])),
                 FEEDS[1]: feed([b]), a: message(), b: message(identifier='two', event='Flash Flood Warning')}
        result = load_cap_alerts(feeds.__getitem__, NOW)
        self.assertEqual(len([name for check in result.values() for name in check['alerts']]), 2)


class CapAggregationTests(unittest.TestCase):
    def service(self, pages=legacy_none, cap=None, clock=None):
        return OfficialAlertService(marine_loader=marine, fetcher=pages, clock=clock or (lambda: NOW),
                                    cap_loader=cap or (lambda now: load_cap_alerts(fake_fetch(), now)))

    def test_current_cap_proof_resolves_old_archives_without_changing_their_issue_dates(self):
        report = self.service(pages=legacy_archives).snapshot()
        self.assertEqual(report['status'], 'ready')
        self.assertEqual(report['alerts'], [])
        for key in SOURCES:
            check = report['checked'][key]
            self.assertEqual(check['reason'], 'archived_statement')
            self.assertTrue(check['issued'].startswith('2025-10-09'))
            self.assertEqual(check['verification_source'], 'cap:feed')

    def test_recent_stale_or_failed_sources_are_not_pretended_inactive(self):
        def recent(_): return statement('A HURRICANE WARNING IS IN EFFECT FOR ANTIGUA. THE NEXT UPDATE WILL BE AT 9AM TODAY.', '6:00 AM ECT TUE, DEC 1, 2026')
        def failed(_): raise OSError('network down')
        for fetcher in [recent, failed]:
            report = self.service(pages=fetcher).snapshot()
            self.assertEqual(report['status'], 'partial')
            self.assertNotEqual(report['checked']['tropical:warning']['state'], 'inactive')

    def test_live_html_warning_survives_empty_cap_feed(self):
        report = self.service(pages=lambda _: statement('A HURRICANE WARNING IS IN EFFECT FOR ANTIGUA.')).snapshot()
        self.assertIn('Hurricane Warning — Antigua', report['alerts'])

    def test_old_archives_stay_unknown_if_cap_is_missing_or_message_is_invalid(self):
        for cap in [lambda now: {'cap:feed': {'state':'unknown','reason':'error','url':FEEDS[0],'alerts':[]}},
                    lambda now: load_cap_alerts(fake_fetch({URL:'bad xml'}),now)]:
            self.assertEqual(self.service(pages=legacy_archives,cap=cap).snapshot()['status'],'partial')

    def test_empty_cap_freshness_boundary_invalidates_cache(self):
        clock = [NOW]
        calls = []
        def cap(now):
            calls.append(now)
            return load_cap_alerts(fake_fetch(body=feed(updated=now-timedelta(minutes=9,seconds=30))),now)
        service = self.service(pages=legacy_archives,cap=cap,clock=lambda:clock[0])
        self.assertEqual(service.snapshot()['status'],'ready')
        clock[0] += timedelta(seconds=31)
        service.snapshot()
        self.assertEqual(len(calls),2)

    def test_cap_outage_retains_unexpired_prior_warning_with_original_clock(self):
        clock=[NOW]
        calls=[]
        def cap(now):
            calls.append(now)
            if len(calls)==1:return load_cap_alerts(fake_fetch({URL:message()}),now)
            return {'cap:feed': {'state':'unknown','reason':'error','url':FEEDS[0],'alerts':[]}}
        service=self.service(cap=cap,clock=lambda:clock[0])
        first=service.snapshot()
        clock[0]+=timedelta(minutes=6)
        second=service.snapshot()
        self.assertEqual(second['alerts'],first['alerts'])
        retained=[value for key,value in second['checked'].items() if key.startswith('cap:') and value.get('cached')]
        self.assertEqual(retained[0]['checked_at'],first['checked_at'])
        self.assertEqual(second['status'],'partial')


if __name__ == '__main__':
    unittest.main()
