"""Publish a country-scoped, source-backed dashboard without a live app server."""
from copy import deepcopy
from datetime import datetime, timedelta, timezone
import json
from pathlib import Path
import sys
import time

COUNTRIES = {'AG': {'name': 'Antigua and Barbuda',
    'source_url': 'https://www.antiguamet.com/Daily_FCast.html'}}


def build_snapshot(country, weather, alerts, now):
    """Check source identity/validity; publication never changes source clocks."""
    info = COUNTRIES.get(country)
    if info is None:
        raise ValueError('No official bulletin provider for this country')
    forecast = weather.get('forecast', {})
    issued = datetime.fromisoformat(forecast['issued_at'])
    limit = datetime.fromisoformat(forecast['valid_until'])
    checked = datetime.fromisoformat(weather.get('checked_at') or '')
    if (weather.get('source_url') != info['source_url'] or weather.get('stale') or
            not issued <= now < limit or not weather.get('is_current') or
            not timedelta(0) <= now-checked < timedelta(minutes=15)):
        raise ValueError('A freshly checked current country bulletin is required')
    if (not isinstance(alerts.get('alerts'), list) or not isinstance(alerts.get('checked'), dict)
            or not alerts['checked']):
        raise ValueError('Structured official alert coverage is required')
    result = {'schema_version': 1, 'country_code': country, 'country_name': info['name'],
        'published_at': now.isoformat(), 'weather': deepcopy(weather), 'alerts': deepcopy(alerts)}
    result['weather']['country_code'] = country
    result['weather']['country_name'] = info['name']
    result['alerts']['country_code'] = country
    return result


def collect(country='AG', previous=None):
    # These loaders fetch only public Met Office/CAP sources. The service import
    # does not start routing workers, a web server, forecasts, or tide requests.
    from cloud_server import load_official_marine_alerts
    from cap_alerts import load_cap_alerts
    from official_alerts import OfficialAlertService
    from official_weather import OfficialWeatherService
    if country not in COUNTRIES:
        raise ValueError('Unsupported official bulletin country')
    # A source can briefly return an invalid page as well as a transport error.
    # Retry the complete check, never stamp the previous snapshot as fresh.
    # Each cold check includes at most three 8s source requests and bounded
    # backoff; three 32s waits plus two 5s pauses fit the workflow's 5m limit.
    for attempt in range(1, 4):
        service = OfficialWeatherService()
        _, weather = service.bulletin(wait_seconds=32, wait_for_refresh=True)
        if weather['is_current'] and not weather['stale']:
            break
        reason = weather.get('error_reason') or (
            'source_check_in_progress' if weather.get('updating') else 'bulletin_unavailable')
        print(json.dumps({'status': 'retrying' if attempt < 3 else 'failed',
            'country': country, 'attempt': attempt, 'reason': reason}),
            file=sys.stderr, flush=True)
        if attempt == 3:
            raise ValueError(f'The official country bulletin could not be checked ({reason})')
        time.sleep(5)
    if previous and previous.get('country_code') == country:
        old_issue = previous.get('weather', {}).get('forecast', {}).get('issued_at')
        if old_issue and weather['forecast']['issued_at'] < old_issue:
            raise ValueError('A country bulletin cannot move back to an older issue')
    alerts_service = OfficialAlertService(marine_loader=load_official_marine_alerts,
        cap_loader=load_cap_alerts, national_loader=lambda: weather)
    # Prior published checks allow the service's existing bounded retention to
    # preserve unresolved, unexpired warnings through a source-specific outage.
    if previous and previous.get('country_code') == country:
        old = previous.get('alerts', {})
        if isinstance(old.get('checked'), dict):
            alerts_service._snapshot = deepcopy(old)
            alerts_service._cached_at = datetime.min.replace(tzinfo=timezone.utc)
    alerts = alerts_service.snapshot()
    return build_snapshot(country, weather, alerts, datetime.now(timezone.utc))


if __name__ == '__main__':
    country, target = sys.argv[1:3]
    prior = json.loads(Path(target).read_text()) if Path(target).exists() else None
    payload = collect(country, prior)
    Path(target).parent.mkdir(parents=True, exist_ok=True)
    Path(target).write_text(json.dumps(payload, ensure_ascii=False, separators=(',', ':')))
    print(json.dumps({'country': country, 'issued_at': payload['weather']['forecast']['issued_at'],
        'alerts': payload['alerts']['alerts'], 'status': payload['alerts']['status']}))
