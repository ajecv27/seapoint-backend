# SeaPoint privacy policy — DRAFT, not ready to publish

Publisher/developer: **PENDING — owner to confirm**  
Privacy and support email: **PENDING — working monitored address required**  
Effective date and final public policy URL: **PENDING**

This draft reflects the reviewed SeaPoint Dart code and public backend. The
publisher must confirm the actual Android bundle, SDKs, platform logging and
backup configuration before replacing these placeholders and publishing it.

## Location and navigation

When you enable Navigation and grant location permission, SeaPoint uses device
location to display your position, calculate trip measurements and provide route
guidance. The current implementation records while Navigation is running; it
does not promise continuous tracking while Android closes or suspends the app.
You can decline or revoke location permission in Android settings.

The routing service receives the selected start and destination coordinates when
you request a route. During live guidance it receives the current position,
accuracy, planned route, active leg and previous guidance points needed to
calculate guidance. These requests use the hosted HTTPS service. The reviewed
application code does not upload the complete stored trip journal as a history
archive.

## Local data

SeaPoint stores preferences, cached official/weather responses, and an active or
most-recent completed trip in app storage on your device. A saved trip can contain
route coordinates, accepted GPS measurements, timestamps and trip measurements.
The recovery dialog lets you discard a recoverable trip. Android's app-data and
uninstall controls can remove local data, subject to the final app's backup and
restore configuration. **The publisher must verify Android backup/data-extraction
rules and describe their actual behaviour here before publication.**

## Weather, maps and external links

Weather and marine requests send the selected forecast location to Open-Meteo.
Official bulletins and warning links use Antigua and Barbuda Meteorological
Services and other official alert sources. Rain playback uses the GitHub-hosted
SeaPoint site, RainViewer observations and published Météo-France/NOAA model
images. Tide requests use SeaPoint's tide service and WorldTides where applicable.
Map tiles/styles/fonts can be served by OpenFreeMap, OpenWaters, Esri, MapLibre
and the configured map providers. Visible map areas and selected forecast/radar
coordinates may be conveyed through these requests.

These providers and the hosting platforms receive normal network information
such as IP addresses, requested URLs and browser/app metadata. Opening an
external bulletin or warning follows that provider's privacy practices.

## Purposes, retention and security

The reviewed code uses these data for weather display, maps, routing, guidance,
trip measurements, recovery and caching. It does not include an advertising SDK
or a dedicated analytics SDK in the reviewed dependency list. **Confirm the final
release and every dependency before declaring that no ads, analytics or tracking
are present.**

The reviewed server suppresses its own request logs for route, guidance and tide
paths. This does not establish the retention behaviour of Render, GitHub or other
providers. **Confirm service access logging, subprocess/error logs, backups and
retention periods; state the actual retention and deletion process here.**

Normal hosted app/service requests use HTTPS. Local development overrides must
not be included in the distributed release. Access to signing keys and service
credentials is restricted to the publisher's configured development/hosting
systems; those credentials are not requested through this privacy document.

## Choices and contact

You may revoke location permission, stop recording, discard a recoverable trip,
or use Android's controls to clear app storage. Contact **PENDING support/privacy
email** with privacy questions or requests concerning data held by the publisher.
**Confirm any applicable children's-use, regional rights and account requirements
with the publisher before finalizing this policy.**
