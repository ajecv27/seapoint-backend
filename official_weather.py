"""Timestamped, shared cache of the official Antigua national forecast.

Forecast prose and marine cautions remain separate from formally verified alerts.
A refresh never changes the bulletin's original issue/validity times.
"""
from copy import deepcopy
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from html.parser import HTMLParser
import re
import threading
import time
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from weather_synopsis import plain_language_synopsis

SOURCE = 'https://www.antiguamet.com/Daily_FCast.html'
LOCAL = timezone(timedelta(hours=-4))
MONTHS = {name: i for i, name in enumerate(('january', 'february', 'march', 'april',
    'may', 'june', 'july', 'august', 'september', 'october', 'november', 'december'), 1)}


def iso(value):
    return value.astimezone(timezone.utc).isoformat()


def aware(value):
    if value.tzinfo is None:
        raise ValueError('An aware clock is required')
    return value.astimezone(timezone.utc)


class BulletinText(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.parts, self.hidden = [], 0

    def handle_starttag(self, tag, attrs):
        if tag in ('script', 'style'):
            self.hidden += 1
        elif tag in ('p', 'br', 'tr', 'td') and not self.hidden:
            self.parts.append(' ')

    def handle_endtag(self, tag):
        if tag in ('script', 'style') and self.hidden:
            self.hidden -= 1
        elif tag in ('p', 'tr', 'td') and not self.hidden:
            self.parts.append(' ')

    def handle_data(self, data):
        if not self.hidden:
            self.parts.append(data)


def complete(text):
    value = re.sub(r'\s+', ' ', text).strip(' :')
    value = re.sub(r'\s+([,.!?;:])', r'\1', value)
    return value + '.' if value and value[-1] not in '.!?' else value


def hour(number, minute, period):
    h, m = int(number), int(minute or 0)
    if not 1 <= h <= 12 or not 0 <= m <= 59:
        raise ValueError('Invalid forecast time')
    return h % 12 + (12 if period.lower() == 'pm' else 0), m


def parse_bulletin(body):
    if not isinstance(body, bytes) or len(body) > 512 * 1024:
        raise ValueError('Invalid official forecast body')
    parser = BulletinText()
    parser.feed(body.decode('utf-8-sig', errors='replace'))
    text = re.sub(r'\s+', ' ', ' '.join(parser.parts)).strip()
    issued = re.search(r'Forecast issued at\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)\s*,?\s*(AST|BOT|UTC|GMT)?\s*on\s*(\d{1,2})/(\d{1,2})/(20\d{2})', text, re.I)
    valid = re.search(r'Valid up to\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)\s+(?:(?:today|tomorrow)\s+)?(?:(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\s+)?(\d{1,2})(?:st|nd|rd|th)?\s+([a-z]+)\s+(20\d{2})', text, re.I)
    if not issued or not valid:
        raise ValueError('Official forecast times are unreadable')
    zone = timezone.utc if (issued[4] or '').upper() in ('UTC', 'GMT') else LOCAL
    issued_at = datetime(int(issued[7]), int(issued[6]), int(issued[5]),
        *hour(issued[1], issued[2], issued[3]), tzinfo=zone)
    month = MONTHS.get(valid[5].lower())
    if month is None:
        raise ValueError('Invalid forecast month')
    valid_until = datetime(int(valid[6]), month, int(valid[4]),
        *hour(valid[1], valid[2], valid[3]), tzinfo=LOCAL)
    if not timedelta(0) < valid_until - issued_at <= timedelta(hours=48):
        raise ValueError('Invalid forecast validity window')
    names = ['Synopsis', 'Weather today', 'Weather tonight', 'Weather tomorrow', 'Winds', 'Seas',
             r'Rainfall to date[^:]{0,80}', 'Sunrise tomorrow', 'Sunset tomorrow']
    headings = list(re.finditer(r'\b(' + '|'.join(name if name.startswith('Rainfall') else re.escape(name) for name in names) + r')\s*:', text, re.I))
    sections = {}
    for i, match in enumerate(headings):
        end = headings[i + 1].start() if i + 1 < len(headings) else len(text)
        sections[match[1].lower()] = complete(text[match.end():end])
    synopsis = sections.get('synopsis', '')
    if not synopsis or len(synopsis) > 3000:
        raise ValueError('Official synopsis is unavailable')
    def temperature(label):
        found = re.search(r'\b' + label + r'\s+(-?\d+(?:\.\d+)?)\s*(?:o|°)?\s*C\b', text, re.I)
        value = float(found[1]) if found else None
        if value is not None and not -20 <= value <= 60:
            raise ValueError('Invalid forecast temperature')
        return value
    seas = sections.get('seas', '')
    notice = next((sentence.strip() for sentence in re.split(r'(?<=[.!?])\s+', seas)
                   if re.search(r'\bsmall\s+craft\b', sentence, re.I)), '')
    return {'issued_at': iso(issued_at), 'valid_until': iso(valid_until),
            'synopsis': plain_language_synopsis(synopsis), 'source_synopsis': synopsis,
            'synopsis_style': 'plain_language',
            'high_c': temperature('High'), 'low_c': temperature('Low'),
            'weather_today': sections.get('weather today', ''),
            'weather_tonight': sections.get('weather tonight', ''),
            'weather_tomorrow': sections.get('weather tomorrow', ''),
            'winds': sections.get('winds', ''), 'seas': seas, 'marine_notice': notice}


@dataclass
class SourceResponse:
    body: bytes | None = None
    etag: str | None = None
    last_modified: str | None = None
    not_modified: bool = False


def fetch_bulletin(etag=None, last_modified=None):
    headers = {'User-Agent': 'SeaPoint-OfficialWeather/1.0',
               'Cache-Control': 'no-cache', 'Pragma': 'no-cache'}
    if etag:
        headers['If-None-Match'] = etag
    if last_modified:
        headers['If-Modified-Since'] = last_modified
    for attempt in range(3):
        try:
            # Revalidate the actual page rather than a shared proxy's cached URL.
            url = SOURCE + '?seapoint_check=' + str(time.time_ns())
            with urlopen(Request(url, headers=headers), timeout=8) as response:
                body = response.read(512 * 1024 + 1)
                if len(body) > 512 * 1024:
                    raise ValueError('Official forecast exceeds size limit')
                return SourceResponse(body, response.headers.get('ETag'), response.headers.get('Last-Modified'))
        except HTTPError as error:
            if error.code == 304:
                return SourceResponse(not_modified=True)
            if error.code not in (408, 429, 500, 502, 503, 504) or attempt == 2:
                raise
        except (URLError, OSError):
            if attempt == 2:
                raise
        time.sleep(attempt + 1)


def failure_reason(error):
    """Report bounded source diagnostics, never exception URLs or server bodies."""
    if isinstance(error, HTTPError):
        return f'source_http_{error.code}'
    if isinstance(error, (URLError, OSError)):
        return 'source_unavailable'
    if isinstance(error, ValueError):
        return {
            'Official forecast times are unreadable': 'bulletin_times_unreadable',
            'Official forecast is outside its validity window': 'bulletin_outside_validity',
            'Official bulletin issue moved backwards': 'bulletin_issue_regressed',
            'No forecast to revalidate': 'no_bulletin_to_revalidate',
        }.get(str(error), 'bulletin_invalid')
    return 'source_check_failed'


class OfficialWeatherService:
    def __init__(self, fetcher=None, clock=None, cache_seconds=60, retry_seconds=15):
        self.fetcher = fetcher or fetch_bulletin
        self.clock = clock or (lambda: datetime.now(timezone.utc))
        self.cache_seconds, self.retry_seconds = cache_seconds, retry_seconds
        self._lock, self._done = threading.Lock(), threading.Event()
        self._raw = self._forecast = None
        self._fetched_at = self._checked_at = self._next_check = None
        self._etag = self._last_modified = None
        self._error = False
        self._error_reason = None
        self._updating = False
        self._done.set()
        self._poll_stop = threading.Event()
        self._poller = None

    def start_polling(self, interval_seconds=15):
        """Check while the server is running, independent of app/GitHub reads."""
        with self._lock:
            if self._poller is not None and self._poller.is_alive():
                return
            self._poll_stop.clear()
            def poll():
                while not self._poll_stop.is_set():
                    self.snapshot()
                    self._poll_stop.wait(interval_seconds)
            self._poller = threading.Thread(target=poll,
                name='seapoint-bulletin-poll', daemon=True)
            self._poller.start()

    def close(self):
        self._poll_stop.set()
        poller = self._poller
        if poller is not None:
            poller.join(timeout=2)

    def _start_locked(self, now):
        if self._updating or self._next_check is not None and now < self._next_check:
            return
        self._updating = True
        self._done.clear()
        threading.Thread(target=self._refresh, name='seapoint-official-weather', daemon=True).start()

    def _refresh(self):
        try:
            response = self.fetcher(self._etag, self._last_modified)
            now = aware(self.clock())
            if response.not_modified:
                if self._forecast is None:
                    raise ValueError('No forecast to revalidate')
                parsed, body = self._forecast, self._raw
            else:
                parsed, body = parse_bulletin(response.body), response.body
            issued = datetime.fromisoformat(parsed['issued_at'])
            expires = datetime.fromisoformat(parsed['valid_until'])
            if issued > now or expires <= now:
                raise ValueError('Official forecast is outside its validity window')
            with self._lock:
                if self._forecast and issued < datetime.fromisoformat(self._forecast['issued_at']):
                    raise ValueError('Official bulletin issue moved backwards')
                self._forecast, self._raw = parsed, body
                if not response.not_modified:
                    self._fetched_at = now
                    self._etag, self._last_modified = response.etag, response.last_modified
                self._checked_at = now
                self._next_check = min(expires, now + timedelta(seconds=self.cache_seconds))
                self._error = False
                self._error_reason = None
        except Exception as error:
            with self._lock:
                self._next_check = aware(self.clock()) + timedelta(seconds=self.retry_seconds)
                self._error = True
                self._error_reason = failure_reason(error)
        finally:
            with self._lock:
                self._updating = False
                self._done.set()

    def snapshot(self):
        with self._lock:
            now = aware(self.clock())
            self._start_locked(now)
            forecast = deepcopy(self._forecast)
            current = forecast is not None and datetime.fromisoformat(forecast['issued_at']) <= now < datetime.fromisoformat(forecast['valid_until'])
            cache_age = max(0, int((now-self._checked_at).total_seconds())) if self._checked_at else None
            stale = bool(self._error or cache_age is not None and cache_age >= self.cache_seconds)
            state = 'stale' if current and stale else 'ready' if current else 'loading' if self._updating and not forecast else 'unavailable'
            return {'service_version': 'official-weather-v1', 'status': state,
                    'automatic_refresh': self._poller is not None and self._poller.is_alive(),
                    'refresh_interval_s': self.cache_seconds,
                    'source_url': SOURCE, 'forecast': forecast, 'is_current': current,
                    'updating': self._updating, 'stale': stale,
                    'error_reason': self._error_reason,
                    'fetched_at': iso(self._fetched_at) if self._fetched_at else None,
                    'checked_at': iso(self._checked_at) if self._checked_at else None,
                    'age_seconds': cache_age,
                    'source_age_seconds': max(0, int((now-datetime.fromisoformat(forecast['issued_at'])).total_seconds())) if forecast else None,
                    'retry_after_s': 2 if self._updating else self.retry_seconds if self._error else 0}

    def bulletin(self, wait_seconds=9, wait_for_refresh=False):
        report = self.snapshot()
        if report['status'] == 'loading' or wait_for_refresh and report['updating']:
            self._done.wait(wait_seconds)
            report = self.snapshot()
        with self._lock:
            return self._raw if report['is_current'] else None, report
