"""A simpler explanation must not become a different weather forecast."""
from copy import deepcopy
import unittest

from official_weather import OfficialWeatherService, SourceResponse, parse_bulletin
from test_official_weather import HTML, NOW, complete
from weather_synopsis import plain_language_synopsis as simplify


CURRENT = ('Available moisture within the low-level windflow will result in a heightened '
           'chance of showers over the Leewards tonight with much drier conditions expected tomorrow.')
PLAIN = ('Showers are more likely across the Leeward Islands tonight. '
         'Much drier weather is expected tomorrow.')


class PlainSynopsisTests(unittest.TestCase):
    def test_new_jargon_in_an_unfamiliar_sentence_keeps_system_place_and_time(self):
        source = ('A tropical wave near Barbuda may increase low level pockets of moisture '
                  'in a moderate to fresh wind flow at 6 pm.')
        self.assertEqual(simplify(source), 'A tropical wave near Barbuda may increase patches '
                         'of moist air in moderate to brisk winds at 6 pm.')

    def test_december_fourth_frequency_wind_and_period_stay_in_plain_words(self):
        source = ('An increase in low level pockets of moisture moving across the area on a '
                  'moderate to fresh wind flow will maintain a heightened chance for shower '
                  'activity over and around the islands frequently during the next 24 hours.')
        expected = ('Frequent showers are more likely over and around the islands during '
                    'the next 24 hours, with moderate to brisk winds.')
        self.assertEqual(simplify(source), expected)
        self.assertEqual(simplify(expected), expected)
        self.assertEqual(simplify(source.replace('the islands', 'Barbuda')),
                         expected.replace('the islands', 'Barbuda'))
        hazard = ' Heavy rain may cause flooding in Antigua, with gusts to 48 km/h.'
        self.assertEqual(simplify(source + hazard), expected + hazard)
        self.assertIn('If', simplify('If ' + source[0].lower() + source[1:]))
        self.assertIn('strong', simplify(source.replace('moderate to fresh', 'strong')))

    def test_cloud_and_moisture_explanation_preserves_places_and_later_hazards(self):
        source = ('Low level cloud patches and pockets of moisture will continue to support '
                  'brief passing showers across the Leeward Islands and British Virgin Islands.')
        expected = ('Brief passing showers will continue across the Leeward Islands '
                    'and British Virgin Islands.')
        self.assertEqual(simplify(source), expected)
        self.assertEqual(simplify(source + ' Heavy rain may cause flooding in Barbuda tonight.'),
                         expected + ' Heavy rain may cause flooding in Barbuda tonight.')
        self.assertIn('If', simplify('If ' + source[0].lower() + source[1:]))

    def test_new_moisture_pocket_wording_remains_plain_as_bulletins_change(self):
        source = ('Available low-level moisture pockets moving across the region on '
                  'the prevailing moderate winds could trigger shower activity.')
        expected = 'Showers are possible as moderate winds bring in moist air.'
        self.assertEqual(simplify(source), expected)
        self.assertEqual(simplify(expected), expected)
        self.assertEqual(simplify(source.replace('could', 'will').replace('activity.', 'activity tonight.')),
            'Showers are expected tonight as moderate winds bring in moist air.')
        self.assertEqual(simplify(source + ' Heavy showers could cause flooding in Barbuda.'),
            expected + ' Heavy showers could cause flooding in Barbuda.')

    def test_plain_wording_does_not_move_named_weather_to_a_different_place(self):
        source = 'Moisture pockets over Barbados may bring heavy rain at 6 pm.'
        self.assertEqual(simplify(source), 'Patches of moist air over Barbados may bring heavy rain at 6 pm.')
        source = 'If low-level moisture increases, showers may occur in Antigua only.'
        self.assertIn('If', simplify(source))
        self.assertIn('Antigua only', simplify(source))

    def test_current_met_wording_becomes_two_complete_everyday_sentences(self):
        self.assertEqual(simplify(CURRENT), PLAIN)
        self.assertNotIn('no rain', simplify(CURRENT).lower())
        self.assertEqual(simplify(PLAIN), PLAIN)

    def test_uncertain_increases_do_not_become_certain_showers(self):
        for modal in ('may', 'could', 'should', 'can'):
            source = f'Moist air {modal} lead to a higher chance of rain tonight.'
            self.assertEqual(simplify(source), f'Rain {modal} become more likely tonight.')
        self.assertEqual(simplify('Moist air will lead to a slight chance of thunderstorms tonight.'),
                         'There is a small chance of thunderstorms tonight.')
        self.assertEqual(simplify('Moist air may lead to a low chance of showers tonight.'),
                         'There may be a small chance of showers tonight.')
        self.assertEqual(simplify('Moist air will lead to a higher chance of showers and rain tonight.'),
                         'Showers and rain are more likely tonight.')

    def test_known_probability_is_kept_instead_of_being_reinterpreted(self):
        self.assertEqual(simplify('A 70 percent or high chance of evening showers.'),
                         'A 70% chance of evening showers.')
        self.assertEqual(simplify('A 20 per cent or slight chance of rain tomorrow.'),
                         'A 20% chance of rain tomorrow.')

    def test_named_storm_hazards_dates_and_strength_remain(self):
        source = ('Hurricane Tammy may bring heavy rain and thunderstorms to Barbuda tomorrow morning. '
                  'A hurricane watch remains in effect until 6 pm Thursday. '
                  'Flooding is possible, with gusts to 80 km/h.')
        self.assertEqual(simplify(source), source)

    def test_cause_cannot_discard_location_time_or_a_weather_hazard(self):
        for cause in ('Moisture over Barbuda', 'Moisture tomorrow morning',
                      'Moist air and strong winds', 'Moisture near Osbourn', 'Moisture at 6 pm'):
            result = simplify(cause + ' may lead to a higher chance of showers.')
            self.assertTrue(result.startswith(cause), result)
            self.assertIn('may', result)

    def test_negation_cancellation_and_unknown_wording_are_not_reinterpreted(self):
        for source in ('No tropical storm warning is in effect.',
                       'Showers are not expected tomorrow.',
                       'Moist air could lead to a higher chance of showers not occurring.',
                       'The flood warning has been cancelled for Antigua only.',
                       'Unfamiliar but qualified official wording should remain intact.'):
            self.assertEqual(simplify(source), source)

    def test_other_common_jargon_is_readable_without_inventing_rain(self):
        self.assertEqual(simplify('An upper-level trough may bring periods of cloudiness.'),
                         'An area of low pressure high in the air may bring cloudy spells.')
        self.assertEqual(simplify('A weak trough could bring convective showers tomorrow.'),
                         'A weak area of low pressure could bring showers tomorrow.')
        self.assertEqual(simplify('Stable conditions are expected. Drier conditions have returned.'),
                         'Settled weather is expected. Drier weather has returned.')

    def test_dry_air_does_not_remove_later_possible_showers(self):
        source = ('Dry and stable air prevailing over the region tonight will continue to '
                  'significantly restrict shower activity. However, some moisture, albeit '
                  'shallow moisture moving into the region tomorrow could trigger some brief '
                  'passing showers across the islands.')
        self.assertEqual(simplify(source),
            'Dry air over the region tonight will continue to limit showers. However, a small '
            'amount of moist air moving into the region tomorrow could trigger some brief '
            'passing showers across the islands.')

    def test_describing_an_airmass_does_not_leave_an_ungrammatical_article(self):
        self.assertEqual(simplify('A warm and dry airmass should limit showers.'),
                         'Warm and dry air should limit showers.')
        self.assertEqual(simplify('A more stable air mass is expected tomorrow.'),
                         'More stable air is expected tomorrow.')
        self.assertEqual(simplify('An unusually stable airmass is expected tomorrow.'),
                         'An unusually stable body of air is expected tomorrow.')

    def test_conditional_outlook_is_not_split_into_an_unconditional_forecast(self):
        source = 'If the winds change, showers may pass, with drier conditions expected tomorrow.'
        self.assertEqual(simplify(source),
                         'If the winds change, showers may pass, with drier weather expected tomorrow.')

    def test_complete_text_is_retained_including_a_later_hazard(self):
        source = CURRENT + ' Winds may strengthen later. Heavy showers could cause flooding.'
        result = simplify(source)
        self.assertTrue(result.endswith('Winds may strengthen later. Heavy showers could cause flooding.'))
        self.assertNotIn('...', result)
        self.assertNotIn('…', result)
        self.assertEqual(simplify(''), '')


class SynopsisIntegrationTests(unittest.TestCase):
    def source(self):
        return HTML.replace(b'Moist air supports brief passing showers', CURRENT.encode())

    def test_existing_client_field_is_plain_and_exact_source_is_retained(self):
        original = parse_bulletin(HTML)
        parsed = parse_bulletin(self.source())
        self.assertEqual(parsed['synopsis'], PLAIN)
        self.assertEqual(parsed['source_synopsis'], CURRENT)
        self.assertEqual(parsed['synopsis_style'], 'plain_language')
        for field in ('issued_at', 'valid_until', 'marine_notice', 'seas', 'winds',
                      'weather_tonight', 'weather_tomorrow', 'high_c', 'low_c'):
            self.assertEqual(parsed[field], original[field])

    def test_shared_cache_keeps_raw_bulletin_and_original_source_clocks(self):
        calls = []
        def fetcher(*args):
            calls.append(args)
            return SourceResponse(self.source())
        service = OfficialWeatherService(fetcher=fetcher, clock=lambda: NOW)
        first = complete(service)
        self.assertEqual(first['forecast']['synopsis'], PLAIN)
        raw, report = service.bulletin()
        self.assertEqual(raw, self.source())
        self.assertEqual(report['forecast']['source_synopsis'], CURRENT)
        self.assertEqual(len(calls), 1)
        second = deepcopy(first)
        second['forecast']['source_synopsis'] = 'mutated'
        self.assertEqual(service.snapshot()['forecast']['source_synopsis'], CURRENT)
        self.assertEqual(service.snapshot()['forecast']['issued_at'], first['forecast']['issued_at'])


if __name__ == '__main__':
    unittest.main()
