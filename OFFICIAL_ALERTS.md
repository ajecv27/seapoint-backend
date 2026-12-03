# Official weather alert coverage

The feed checks four official marine products (small-craft and high-surf advisory/
warning), six official tropical/flood statement URLs, and the Met Office's
WMO-registered CAP active-alert channel. It recognizes
local tropical-storm/hurricane watches and warnings, flood products, and separate
Antigua/Barbuda alert levels. An old public page is not proof of an active alert.
Issue time, validity, explicit locality, operative wording and cancellation are
checked. Negated, conditional and future cancellations do not clear current
warnings; cancelling one island does not cancel another.

Marine timing is evaluated independently for Antigua and Barbuda. A failed or
ambiguous check is unknown, rather than verified inactive. Named cached alerts
are retained only within their original validity bounds. Verified cancellations
and changed source scopes clear old alerts. Refreshes are singleflight and cached
for five minutes, with alert validity boundaries honored before the normal TTL.

`/alerts` returns `alerts`, canonical `links`, `alert_sources`, `status`,
`checked_at`, per-source `checked` results and `coverage`. Status is `ready`,
`partial` or `unavailable`. Empty incomplete reports return HTTP503 so older
clients do not mistake failed checks for an all-clear. The updated client reads
structured200/503 reports and shows incomplete coverage as unverified. Each
source includes current names, original check times and applicable validity.

Official source pages can retain archived or stale documents. These remain
unverified when their current status cannot be established; this feed does not
claim exhaustive coverage of every possible future product. The Weather card
shows current verified or explicitly cached/unverified notices above the daily
forecasts, not predicted warnings for future forecast dates.

No fixture alert or weather data is returned by production. Unit tests use
injected clocks/readers; live-source checks verify old/foreign products cannot
become current local warnings. No extra dependency or API key is required.

Run `python -m unittest discover -s tests -p 'test_*.py'` with existing dependencies.

## Official forecast freshness

`Publish official weather` independently checks public Met Office sources every
five minutes and publishes a country-scoped snapshot on the `weather-data`
branch at `AG/latest.json`. It does not query paid weather or tide APIs. Country
metadata, the exact source synopsis, and all original issue/check/expiry bounds
are retained. A fresh, current national bulletin is required before publishing;
the collector captures that same bulletin for marine-alert reconciliation.

The Android dashboard checks the Met Office national forecast page directly on
opening/resume and every minute while open, sharing that read between weather
and alerts. It validates the country heading, original issue/expiry, temperatures
and complete synopsis. A missed publishing schedule does not block a successful
direct check. The static snapshot and live backend are fallbacks, with bounded
automatic retries while a server wakes up. A new forced refresh during an active
request is queued. A fresh national marine declaration supplements other alert
sources immediately; its absence alone cannot establish a complete all-clear.
Original source clocks and warning bounds are preserved. Current providers cover
Antigua and Barbuda only; unsupported countries do not receive Antigua data.

The compact dashboard omits Weather/Marine update rows, saved prefixes and
bulletin timing/cache footer tags. Original source details remain in its tooltip,
and expired synopsis text is not displayed as a current forecast.

`GET /official-weather` exposes the current Antigua Met Office national forecast
with its original `issued_at` and `valid_until`, separate retrieval/check times,
cache age and source age. Initial refresh returns HTTP 202 immediately; a current
forecast returns 200. A failed refresh keeps a still-valid saved report with
`status: stale`; an expired or unverified report is not advertised as current.
Conditional HTTP revalidation does not rewrite the bulletin's issue time.

The dashboard's `forecast.synopsis` explains the official discussion in everyday
language. Recognized jargon is simplified without generating a new forecast or
adding confidence. Locations, timing, probabilities, negation and hazard
sentences remain; unfamiliar wording is retained instead of guessed. Sentences
are complete, without an arbitrary character cutoff. `source_synopsis` retains
the exact extracted official discussion and `synopsis_style: plain_language`
identifies the adaptation. The source link and raw `/bulletin` remain available.
Marine notices, formal alert names and the Met Office's issue/validity times
are unchanged. Conversion happens once per bulletin refresh, uses no extra
service or key, and works with the existing phone client's synopsis field.

The existing `/bulletin` HTML endpoint shares the same five-minute source cache.
Concurrent requests share a refresh. Marine cautions in the daily forecast are
preserved as forecast prose, separately from formally verified alert products.
Commented-out and non-official marine links cannot override visible official
links. Alert start and expiry boundaries are checked at response time as well as
when serving cached results.

Some official tropical/flood pages retain old documents. Reading those pages
successfully is not proof of a current all-clear. Missing verification remains
separate from a verified empty alert list.

## Current CAP alerts and archived statements

The [WMO authority register](https://alertingauthority.wmo.int/authorities.php?recId=311)
lists the Antigua and Barbuda Meteorological Service's primary CAP feed at
`https://atg-primary.capews.com/capews/public/atom?type=cap`. Its country backup is
`https://atg-secondary.capews.com/capews/public/atom?type=cap`. Both use the same
public active-alert format; the backup also serves historical CAP messages from
the verified `ABMS_Met_Office` sender. Feeds are fetched in parallel, with valid
mirror entries merged so an empty counterpart cannot hide another warning.

A complete active feed must have the expected Atom identity and a generated
timestamp less than ten minutes old. A one-minute clock allowance covers feed
generation during the request. Stale, malformed, paginated or unreachable feeds
cannot establish absence. Document links are limited to the official country
CAP hosts and public CAP paths. XML entity declarations are rejected.

Only Actual/Public Met Office messages become weather alerts. Tests, exercises,
private messages and other issuers do not. Locality, issue/effective/expiry times,
updates and exact cancellation references are checked. A forecast hazard's onset
does not hide a warning already in effect. Unexpired known warnings survive a
later feed outage with their original observation clocks.

Static tropical/flood statements more than three days old may be classified as
archived only when corroborated by the current, completely readable active feed.
The original statement's issue time remains unchanged; `verification_source`
and `verification_url` record the corroboration. Current active HTML/PDF warnings
are preserved. Recent stale, failed or unreadable statement checks remain unknown.
Marine cautions in the daily synopsis remain separate from formal alerts.

The current national bulletin is also checked independently for explicit marine
declarations such as “a small craft advisory remains in effect.” This can be
newer than a separately published PDF or the CAP feed. Such declarations appear
as named alerts linked to the current bulletin. “Small craft operators should
exercise caution” alone does not establish a formal advisory. Matching current
scoped products are not displayed twice.

The shared weather cache finishes an in-flight revalidation before the national
alert check uses it. A saved declaration keeps its original clocks and is marked
as saved; an unreadable or expired national marine section keeps verification
incomplete. The bulletin validity bounds the evidence and is not advertised as
the advisory's expiry time.

The server correction works with the installed dashboard. The small
`android-client/official-alerts-update.ps1` client update also allows future alert
links to open the official CAP detail pages and labels their source in the
existing diagnostics. It changes only the reviewed alert helper, uses file
checksums and backups, and includes no original private source code.
