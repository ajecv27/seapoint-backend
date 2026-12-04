"""Plain-language wording of the Met Office synopsis, without a new forecast.

Keep all sentences and qualifications. Only recognized wording is rewritten;
unfamiliar passages remain intact rather than inventing weather or certainty.
"""
import re


def _replace(text, pattern, replacement):
    return re.sub(pattern, replacement, text, flags=re.I)


def _capital(text):
    return text[:1].upper() + text[1:]


def _chance_sentence(sentence):
    frequent = re.fullmatch(
        r'An increase in low[- ]level pockets of moisture moving across the area on a '
        r'moderate to fresh wind\s*flow will maintain a (?:heightened|higher|increased) '
        r'chance (?:for|of) (?:shower activity|showers) '
        r'(?P<place>over and around [^.!?]+?) frequently during the next '
        r'(?P<hours>\d+) hours[.!?]?', sentence, re.I)
    if frequent:
        return (f"Frequent showers are more likely {frequent['place']} during the next "
                f"{frequent['hours']} hours, with moderate to brisk winds.")
    clouds = re.fullmatch(
        r'Low[- ]level cloud patches and pockets of moisture will continue to support '
        r'(?P<event>(?:(?:brief|passing|scattered|isolated|heavy|light)\s+)*'
        r'(?:showers|rain|thunderstorms))(?P<place>\s+across\s+[^.!?]+)[.!?]?', sentence, re.I)
    if clouds:
        return f"{_capital(clouds['event'])} will continue{clouds['place']}."
    # A common bulletin explains possible showers via generic moist-air motion.
    # Rephrase that whole explanation; retain the source's likelihood and wind
    # strength rather than leaving a string of individually replaced jargon.
    moist = re.fullmatch(
        r'(?:available|some|lingering|shallow)?\s*(?:low[- ]level\s+)?'
        r'moisture(?:\s+pockets)?\s+moving\s+(?:across|through|into|over)\s+'
        r'the\s+(?:region|area)(?:\s+on\s+the\s+(?:prevailing\s+)?'
        r'(?P<wind>light|moderate|fresh|strong)\s+winds)?\s+'
        r'(?P<modal>could|may|can|should|will)\s+(?:trigger|produce|bring|support)\s+'
        r'(?P<event>(?:(?:brief|passing|scattered|isolated|heavy|light|moderate)\s+)*'
        r'(?:shower activity|showers|rain|thunderstorms))'
        r'(?P<time>\s+(?:today|tonight|tomorrow|this morning|this afternoon|this evening))?[.!?]?',
        sentence, re.I)
    if moist:
        event = re.sub(r'\bshower activity\b', 'showers', moist['event'].lower())
        likelihood = 'expected' if moist['modal'].lower() == 'will' else (
            'likely' if moist['modal'].lower() == 'should' else 'possible')
        verb = 'are' if event.endswith(('showers', 'thunderstorms')) else 'is'
        cause = (moist['wind'].lower() + ' winds bring in moist air' if moist['wind']
                 else 'moist air moves through the area')
        return f"{_capital(event)} {verb} {likelihood}{moist['time'] or ''} as {cause}."
    match = re.fullmatch(
        r'(?P<cause>.+?)\s+(?P<modal>will|should|may|could|can|is expected to)\s+'
        r'(?:result in|lead to|bring)\s+(?:a\s+)?'
        r'(?P<chance>heightened|increased|higher|high|slight|low)?\s*chance of\s+'
        r'(?P<event>(?:(?:brief|passing|scattered|isolated|heavy|light|moderate|'
        r'localised|localized)\s+)*(?:showers|rain|thunderstorms)'
        r'(?:\s+and\s+(?:thunderstorms|showers|rain))?)(?P<detail>[^.!?]*)[.!?]?',
        sentence, re.I)
    if not match:
        return sentence
    cause = match['cause']
    # Omit only a generic explanation about moist air. Keep named systems,
    # locations, numbers and timing even when they occur before the outcome.
    generic_air = {'a', 'the', 'available', 'increased', 'some', 'lingering', 'shallow',
                   'moisture', 'moist', 'air', 'airmass', 'mass', 'within', 'low',
                   'level', 'windflow', 'wind', 'flow', 'and', 'in'}
    if any(word not in generic_air for word in re.findall(r'\w+', cause.lower())):
        return sentence
    if re.search(r'\b(?:not|no|never|decreasing|increasing|ending|stopping)\b', match['detail'], re.I):
        return sentence
    event, detail = match['event'].lower(), match['detail']
    modal, chance = match['modal'].lower(), (match['chance'] or '').lower()
    plural = ' and ' in event or event.endswith(('showers', 'thunderstorms'))
    if chance in ('slight', 'low'):
        verb = 'is' if modal in ('will', 'is expected to') else modal + ' be'
        return f'There {verb} a small chance of {event}{detail}.'
    if chance in ('heightened', 'increased', 'higher', 'high'):
        likelihood = 'more likely' if chance != 'high' else 'likely'
        verb = ('are' if plural else 'is') if modal in ('will', 'is expected to') else modal + ' become'
        return f'{_capital(event)} {verb} {likelihood}{detail}.'
    verb = ('are' if plural else 'is') if modal in ('will', 'is expected to') else modal + ' be'
    return f'{_capital(event)} {verb} possible{detail}.'


def plain_language_synopsis(source):
    """Simplify known jargon, retaining places, periods, hazards and likelihood."""
    text = re.sub(r'\s+', ' ', source).strip()
    if not text:
        return ''
    # Turn a trailing weather change into a separate complete sentence, keeping
    # the timing rather than guessing it from the server/phone clock.
    sentences = []
    for sentence in re.split(r'(?<=[.!?])\s+', text):
        if not re.search(r'\b(?:if|unless|provided|depending|whether)\b', sentence, re.I):
            sentence = _replace(sentence,
                r'\s+with\s+((?:(?:much|slightly|generally|mostly)\s+)?'
                r'(?:drier|wetter|cooler|warmer|windier|calmer|settled|dry)\s+(?:conditions|weather))'
                r'\s+expected\s+([^.!?]+)',
                lambda m: '. ' + _capital(_replace(m[1], r'\bconditions\b', 'weather')) + ' is expected ' + m[2])
        sentences.append(sentence)
    text = ' '.join(sentences)
    text = ' '.join(_chance_sentence(sentence.strip())
                    for sentence in re.split(r'(?<=[.!?])\s+', text) if sentence.strip())
    replacements = (
        (r'\bLeewards\b', 'Leeward Islands'),
        (r'\bWindwards\b', 'Windward Islands'),
        (r'\bover the (Leeward|Windward) Islands\b', r'across the \1 Islands'),
        (r'\bavailable moisture within the low[- ]level wind\s*flow\b', 'moist air moving through the area'),
        (r'\bdry and stable air prevailing\b', 'dry air'),
        (r'\b(?:some )?moisture,? albeit shallow moisture\b', 'a small amount of moist air'),
        (r'\b(?:a|an) ((?:(?:more|less|relatively|generally) )?'
         r'(?:drier|dry|moist|wetter|warm|cool|stable|unstable)'
         r'(?: and (?:dry|moist|warm|cool|stable|unstable))?) air\s*mass\b', r'\1 air'),
        (r'\b(drier|dry|moist|wetter|warm|cool) air\s*mass\b', r'\1 air'),
        (r'\bair\s*mass\b', 'body of air'),
        (r'\blow[- ]level (?:pockets|patches) of moisture\b', 'patches of moist air'),
        (r'\b(?:a\s+)?moderate to fresh wind\s*flow\b', 'moderate to brisk winds'),
        (r'\bheightened chance (?:for|of)\b', 'higher chance of'),
        (r'\bmoisture advection\b', 'moist air moving in'),
        (r'\blow[- ]level wind\s*flow\b', 'winds near the ground'),
        (r'\bwindflow\b', 'winds'),
        (r'\bwind flow\b', 'winds'),
        (r'\bshallow moisture\b', 'a small amount of moist air'),
        (r'\bavailable moisture\b', 'moist air'),
        (r'\b(?:available\s+)?low[- ]level moisture(?: pockets)?\b', 'moist air'),
        (r'\bmoisture pockets\b', 'patches of moist air'),
        (r'\bprevailing\s+(light|moderate|fresh|strong)\s+winds\b', r'\1 winds'),
        (r'\b(a|an|the) upper[- ]level trough\b',
         lambda m: ('the' if m[1].lower() == 'the' else 'an') + ' area of low pressure high in the air'),
        (r'\bupper[- ]level trough\b', 'low pressure high in the air'),
        (r'\ba weak trough\b', 'a weak area of low pressure'),
        (r'\ba trough\b', 'an area of low pressure'),
        (r'\bthe trough\b', 'the area of low pressure'),
        (r'\b(a|the) high[- ]pressure ridge\b',
         lambda m: ('the' if m[1].lower() == 'the' else 'an') + ' area of high pressure'),
        (r'\bhigh[- ]pressure ridge\b', 'area of high pressure'),
        (r'\ba ridge of high pressure\b', 'an area of high pressure'),
        (r'\b(?:significantly )?restrict shower activity\b', 'limit showers'),
        (r'\bshower activity\b', 'showers'),
        (r'\bconvective showers\b', 'showers'),
        (r'\bconvective activity\b', 'the growth of rain clouds'),
        (r'\bperiods of cloudiness\b', 'cloudy spells'),
        (r'\bcloudiness\b', 'cloud'),
        (r'\bheightened chance\b', 'higher chance'),
        (r'\b(drier|wetter|dry|stable|unsettled) conditions(?: (are|were|have|remain))?\b',
         lambda m: m[1].lower().replace('stable', 'settled').replace('unsettled', 'changeable') + ' weather' +
         ({'are': ' is', 'were': ' was', 'have': ' has', 'remain': ' remains'}.get((m[2] or '').lower(), ''))),
        (r'\b(?:significantly )?inhibit showers\b', 'limit showers'),
        (r'\binclement weather\b', 'bad weather'),
        (r'\b(\d+(?:\.\d+)?) (?:percent|per cent)(?: or (?:slight|low|moderate|high))? chance\b', r'\1% chance'),
    )
    for pattern, replacement in replacements:
        text = _replace(text, pattern, replacement)
    text = ' '.join(_capital(part) for part in re.split(r'(?<=[.!?])\s+', text))
    return text if text[-1] in '.!?' else text + '.'
