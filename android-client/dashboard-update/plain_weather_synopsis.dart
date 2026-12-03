/// Adapt wording only: source places, hazards, numbers and uncertainty stay.
String plainWeatherSynopsis(String source) {
  var text = source.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty) return '';
  final generic = RegExp(
    r'^(?:available|some|lingering|shallow)?\s*(?:low[- ]level\s+)?'
    r'moisture(?:\s+pockets)?\s+moving\s+(?:across|through|into|over)\s+'
    r'the\s+(?:region|area)(?:\s+on\s+the\s+(?:prevailing\s+)?'
    r'(?<wind>light|moderate|fresh|strong)\s+winds)?\s+'
    r'(?<modal>could|may|can|should|will)\s+(?:trigger|produce|bring|support)\s+'
    r'(?<event>(?:(?:brief|passing|scattered|isolated|heavy|light|moderate)\s+)*'
    r'(?:shower activity|showers|rain|thunderstorms))'
    r'(?<time>\s+(?:today|tonight|tomorrow|this morning|this afternoon|this evening))?[.!?]?$',
    caseSensitive: false);
  final sentences = text.split(RegExp(r'(?<=[.!?])\s+')).map((sentence) {
    final clouds = RegExp(r'^Low[- ]level cloud patches and pockets of moisture '
        r'will continue to support ((?:(?:brief|passing|scattered|isolated|heavy|light)\s+)*'
        r'(?:showers|rain|thunderstorms))(\s+across\s+[^.!?]+)[.!?]?$',
        caseSensitive: false).firstMatch(sentence);
    if (clouds != null) {
      final event = clouds[1]!;
      return '${event[0].toUpperCase()}${event.substring(1)} will continue${clouds[2]}.';
    }
    final match = generic.firstMatch(sentence);
    if (match == null) return sentence;
    final event = match.namedGroup('event')!.toLowerCase().replaceAll('shower activity', 'showers');
    final modal = match.namedGroup('modal')!.toLowerCase();
    final likelihood = modal == 'will' ? 'expected' : modal == 'should' ? 'likely' : 'possible';
    final verb = event.endsWith('showers') || event.endsWith('thunderstorms') ? 'are' : 'is';
    final wind = match.namedGroup('wind');
    final cause = wind == null ? 'moist air moves through the area'
        : '${wind.toLowerCase()} winds bring in moist air';
    return '${event[0].toUpperCase()}${event.substring(1)} $verb $likelihood'
        '${match.namedGroup('time') ?? ''} as $cause.';
  });
  text = sentences.join(' ');
  final terms = <String, String>{
    r'\b(?:available\s+)?low[- ]level moisture(?: pockets)?\b': 'moist air',
    r'\bmoisture pockets\b': 'patches of moist air',
    r'\bavailable moisture\b': 'moist air',
    r'\bshallow moisture\b': 'a small amount of moist air',
    r'\bmoisture advection\b': 'moist air moving in',
    r'\blow[- ]level wind\s*flow\b': 'winds near the ground',
    r'\bwindflow\b': 'winds',
    r'\bshower activity\b': 'showers',
    r'\bconvective showers\b': 'showers',
    r'\bconvective activity\b': 'the growth of rain clouds',
    r'\bperiods of cloudiness\b': 'cloudy spells',
    r'\binclement weather\b': 'bad weather',
  };
  for (final entry in terms.entries) {
    text = text.replaceAll(RegExp(entry.key, caseSensitive: false), entry.value);
  }
  text = text.replaceAllMapped(RegExp(r'\bprevailing\s+(light|moderate|fresh|strong)\s+winds\b',
      caseSensitive: false), (m) => '${m[1]!.toLowerCase()} winds');
  return text;
}
