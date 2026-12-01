"""Met Office alerts from its WMO-registered CAP channel and country mirror.

Registry: https://alertingauthority.wmo.int/authorities.php?recId=311
The primary and secondary country endpoints share CAP.CAP's active-alert API.
Only Actual/Public messages from the verified Met Office sender are displayed.
"""
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timedelta, timezone
import hashlib
import re
from urllib.parse import urlparse
from urllib.request import Request, urlopen
import xml.etree.ElementTree as ET

FEEDS = (
    'https://atg-primary.capews.com/capews/public/atom?type=cap',
    'https://atg-secondary.capews.com/capews/public/atom?type=cap',
)
HOSTS = {urlparse(url).hostname for url in FEEDS}
ATOM = '{http://www.w3.org/2005/Atom}'
CAP = '{urn:oasis:names:tc:emergency:cap:1.2}'
MAX_AGE = timedelta(minutes=10)
CLOCK_SKEW = timedelta(minutes=1)
MET_SENDERS = {'abms_met_office', 'metoffice@ab.gov.ag'}


def stamp(text):
    if not isinstance(text, str) or not re.search(r'(?:Z|[+-]\d\d:\d\d)$', text):
        raise ValueError('CAP timestamp needs an explicit time zone')
    return datetime.fromisoformat(text.replace('Z', '+00:00')).astimezone(timezone.utc)


def xml(body, root):
    if isinstance(body, str):
        body = body.encode()
    if not isinstance(body, bytes) or len(body) > 2 * 1024 * 1024:
        raise ValueError('Invalid CAP body size')
    if re.search(br'<!\s*(?:DOCTYPE|ENTITY)', body, re.I):
        raise ValueError('CAP external/entity declarations are not supported')
    document = ET.fromstring(body)
    if document.tag != root:
        raise ValueError('Unexpected CAP document type')
    return document


def safe_url(url, document=False):
    parsed = urlparse(url)
    if (parsed.scheme != 'https' or parsed.hostname not in HOSTS or
            parsed.username or parsed.password or parsed.port not in (None, 443)):
        raise ValueError('Untrusted CAP URL')
    if document and not parsed.path.startswith('/capews/public/cap/'):
        raise ValueError('Not a public CAP document URL')
    if document and (parsed.query or parsed.fragment):
        raise ValueError('Unexpected CAP document query')
    return url


def fetch(url):
    safe_url(url)
    request = Request(url, headers={'User-Agent': 'SeaPoint-OfficialAlerts/1.1',
                                    'Cache-Control': 'no-cache'})
    with urlopen(request, timeout=3) as response:
        safe_url(response.geturl())
        return response.read(2 * 1024 * 1024 + 1)


def check(state, reason, url, **metadata):
    return dict(state=state, active=state == 'active', reason=reason,
                url=url, alerts=[], **metadata)


def parse_feed(body, url, now):
    root = xml(body, ATOM + 'feed')
    if root.findtext(ATOM + 'id', '').strip() != url:
        raise ValueError('CAP feed identity differs')
    if 'Active Alerts' not in root.findtext(ATOM + 'title', ''):
        raise ValueError('Not an active-alert feed')
    updated = stamp(root.findtext(ATOM + 'updated', ''))
    # The remote feed is generated after request-start, and its clock may be
    # slightly ahead. This bounded allowance does not accept stale feeds.
    if not -CLOCK_SKEW <= now - updated < MAX_AGE:
        raise ValueError('CAP feed is out of date')
    if any(link.get('rel') == 'next' for link in root.findall(ATOM + 'link')):
        raise ValueError('Incomplete paginated CAP feed')
    entries = root.findall(ATOM + 'entry')
    if len(entries) > 40:
        raise ValueError('CAP entry limit exceeded')
    urls = []
    for entry in entries:
        embedded = entry.find('.//' + CAP + 'alert')
        if embedded is not None:
            urls.append((None, ET.tostring(embedded)))
            continue
        links = [link for link in entry.findall(ATOM + 'link')
                 if link.get('type', '').split(';')[0] in ('application/cap+xml', 'application/xml', 'text/xml')]
        if not links:
            links = [link for link in entry.findall(ATOM + 'link')
                     if '/capews/public/cap/' in link.get('href', '')]
        if len(links) != 1:
            raise ValueError('Missing or ambiguous CAP entry link')
        urls.append((safe_url(links[0].get('href', ''), document=True), None))
    return updated, urls


def parse_message(body, url, now):
    root = xml(body, CAP + 'alert')
    get = lambda name: root.findtext(CAP + name, '').strip()
    identifier, sender = get('identifier'), get('sender')
    if not identifier or not sender:
        raise ValueError('Missing CAP message identity')
    sent = stamp(get('sent'))
    if sent > now:
        raise ValueError('Future CAP message')
    status, scope, kind = get('status'), get('scope'), get('msgType')
    if status not in {'Actual', 'Exercise', 'System', 'Test', 'Draft'} or scope not in {'Public', 'Restricted', 'Private'}:
        raise ValueError('Invalid CAP status/scope')
    base = dict(identifier=identifier, sender=sender, sent=sent, kind=kind,
                url=url, references=[], infos=[])
    if status != 'Actual' or scope != 'Public' or sender.casefold() not in MET_SENDERS:
        return dict(base, ignored=True)
    if kind not in {'Alert', 'Update', 'Cancel', 'Ack', 'Error'}:
        raise ValueError('Invalid CAP message type')
    for value in get('references').split():
        parts = value.split(',')
        if len(parts) != 3:
            raise ValueError('Invalid CAP reference')
        reference_time = stamp(parts[2])
        if reference_time > sent:
            raise ValueError('CAP reference is newer than message')
        base['references'].append((parts[0], parts[1], reference_time))
    if kind in {'Update', 'Cancel'} and not base['references']:
        raise ValueError('CAP update/cancel has no references')
    if kind in {'Cancel', 'Ack', 'Error'}:
        return base
    infos = root.findall(CAP + 'info')
    english = [info for info in infos if info.findtext(CAP + 'language', 'en-US').lower().startswith('en')]
    if not english:
        raise ValueError('No readable CAP information')
    for info in english:
        text = lambda name: info.findtext(CAP + name, '').strip()
        event = re.sub(r'\s+', ' ', text('event'))
        if not event or len(event) > 200:
            raise ValueError('Missing or excessive CAP event label')
        effective = stamp(text('effective')) if text('effective') else sent
        expires = stamp(text('expires')) if text('expires') else None
        if expires is not None and (expires < effective or expires < sent):
            raise ValueError('Invalid CAP validity interval')
        areas = info.findall(CAP + 'area')
        if not areas:
            raise ValueError('Missing CAP locality')
        islands = set()
        for area in areas:
            description = area.findtext(CAP + 'areaDesc', '')
            scopes = re.split(r'\b(?:EXCEPT|EXCLUDING|EXCLUDES|OTHER\s+THAN|BUT\s+NOT)\b', description, maxsplit=1, flags=re.I)
            local = {island for island in ('Antigua', 'Barbuda')
                     if re.search(r'\b' + island + r'\b', scopes[0], re.I)}
            excluded = {island for island in ('Antigua', 'Barbuda')
                        if len(scopes) > 1 and re.search(r'\b' + island + r'\b', scopes[1], re.I)}
            local -= excluded
            islands.update(local)
            if not local and len(excluded) != 2 and not re.search(r'\b(?:Barbados|BVI|British Virgin Islands|Anguilla|Montserrat|Saint Kitts|St\.? Kitts|Nevis)\b', description, re.I):
                raise ValueError('CAP locality cannot be confirmed')
        if not islands:
            continue
        base['infos'].append(dict(event=event, effective=effective, expires=expires,
                                  islands=[island for island in ('Antigua', 'Barbuda') if island in islands]))
    return base


def load_cap_alerts(fetcher=None, now=None):
    """One verified active-feed source, with bounded primary/mirror failover."""
    fetcher = fetcher or fetch
    now = now or datetime.now(timezone.utc)
    errors = {}
    valid = []
    with ThreadPoolExecutor(max_workers=2) as pool:
        futures = {pool.submit(fetcher, url): url for url in FEEDS}
        for future in as_completed(futures):
            url = futures[future]
            try:
                updated, entries = parse_feed(future.result(), url, now)
                valid.append((url, updated, entries))
            except Exception:
                errors[url] = 'source_unavailable_or_invalid'
    if not valid:
        return {'cap:feed': check('unknown', 'cap_feed_unavailable', FEEDS[0], endpoint_errors=errors)}
    # Merge mirrors conservatively: an empty or lagging counterpart cannot
    # remove an alert found by the other country endpoint.
    valid.sort(key=lambda item: FEEDS.index(item[0]))
    url = valid[0][0]
    updated = min(item[1] for item in valid)
    combined = {}
    for _, _, candidates in valid:
        for link, embedded in candidates:
            key = urlparse(link).path if link else hashlib.sha256(embedded).hexdigest()
            combined.setdefault(key, (link, embedded))
    entries = list(combined.values())
    if len(entries) > 40:
        return {'cap:feed': check('unknown', 'cap_entry_limit', url)}
    result = {'cap:feed': check('inactive', 'active_feed_verified', url,
        feed_updated=updated.isoformat(), fresh_until=min(updated + MAX_AGE, now + timedelta(minutes=5)).isoformat(),
        endpoint_errors=errors, entry_count=len(entries), endpoints_verified=[item[0] for item in valid],
        authority='Antigua and Barbuda Meteorological Service',
        authority_registry='https://alertingauthority.wmo.int/authorities.php?recId=311')}
    messages = []
    with ThreadPoolExecutor(max_workers=4) as pool:
        jobs = [(link or url, pool.submit(fetcher, link) if link else None, embedded)
                for link, embedded in entries]
        for index, (link, future, embedded) in enumerate(jobs):
            try:
                messages.append(parse_message(future.result() if future else embedded, link, now))
            except Exception:
                result['cap:invalid:' + str(index)] = check('unknown', 'cap_message_unreadable', link)
    live = {}
    for message in sorted(messages, key=lambda item: item['sent']):
        if message.get('ignored'):
            continue
        if message['kind'] in {'Update', 'Cancel'}:
            for reference in message['references']:
                if reference[0].casefold() == message['sender'].casefold():
                    live.pop((reference[0].casefold(), reference[1], reference[2]), None)
        if message['kind'] in {'Alert', 'Update'}:
            live[(message['sender'].casefold(), message['identifier'], message['sent'])] = message
    for identity, message in live.items():
        code = hashlib.sha256(repr(identity).encode()).hexdigest()[:20]
        for index, info in enumerate(message['infos']):
            expiry, start = info['expires'], info['effective']
            state, reason = ('inactive', 'expired') if expiry is not None and now >= expiry else (
                ('inactive', 'not_started') if start > now else ('active', 'active'))
            label = info['event'] + ' — ' + ' and '.join(info['islands'])
            public_url = message['url'].replace('/capews/public/cap/', '/capews/public/alert/view/', 1)
            source = check(state, reason, public_url, cap_document_url=message['url'], issued=message['sent'].isoformat(),
                starts=start.isoformat(), locations=info['islands'],
                cap_identifier=message['identifier'], cap_sender=message['sender'],
                fresh_until=(expiry or now + timedelta(hours=6)).isoformat())
            if expiry is not None:
                source['expires'] = expiry.isoformat()
            if state == 'active':
                source['alerts'] = [label]
            result['cap:' + code + ':' + str(index)] = source
    return result
