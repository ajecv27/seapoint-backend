# SeaPoint dashboard update

## Refresh on opening

The combined `dashboard-cleanup-update.ps1` now checks the Antigua Met Office
national forecast page directly when the app opens or resumes, and every minute
while the dashboard is open. Weather and alerts share one direct request. The
published snapshot and application server remain fallbacks; a missed GitHub
schedule cannot prevent a successful direct Met Office check from updating the
card. Opening/resuming also refreshes weather and marine conditions without
forcing an extra tide request.

The current national marine declaration can show a small craft advisory while
other alert sources are still loading. National absence alone never establishes
“No alerts.” Other verified warnings retain their own sources and expiry bounds.
Transient server timeouts, HTTP 202 and gateway failures retry automatically;
a forced check arriving during an active refresh is queued rather than dropped.

All source dates, actual issue/expiry times, country identity and alert bounds
remain authoritative. Old data is never made current by changing its clocks.
Expired synopsis text is omitted. Weather/Marine update rows, saved-synopsis
prefixes, and bulletin issue/saved/out-of-date footer tags are removed from the
visible dashboard. Detailed source times remain available in the source tooltip.
A missing current report shows a short checking/unavailable message.

Recognized Met Office jargon is rewritten in plain terms without changing places,
probability, timing, negation or hazards. The current location picker covers
Antigua and Barbuda; the synopsis names the selected island. Unsupported countries
are rejected instead of receiving Antigua data.

The December 4 moisture/wind discussion is shortened to a complete sentence about
more likely, frequent showers, retaining its location, 24-hour period and wind
strength. The original synopsis and the advisory's coastal scope remain intact.

## Automatic source recovery

The phone retries a temporary Met Office timeout or gateway error within the same
opening check, sharing those attempts between weather and national marine alerts.
Retries stop after three attempts; retained reports keep their original source
clocks and expiry. An older response cannot replace a known newer issue.

The running backend checks the bulletin every minute without waiting for an app
request or a GitHub schedule. Both weather and alert caches use one-minute checks.
Source requests bypass shared caches and retry temporary transport errors three
times. The snapshot publisher waits for those bounded retries before deciding
whether publication is possible. Its five-minute GitHub schedule remains a backup;
GitHub scheduling is best effort and is not the phone's source of truth.

## Bulletin advisories on the card

The Official Weather card shows the current bulletin's marine declaration even
when other alert feeds cannot complete their checks. A bulletin saying “Small
Craft and High Surf Advisories are in Effect” remains visible as written.
Actual warnings from the other official feeds remain visible alongside it.
Both the Alerts row and the Marine advisory use red text to distinguish them
from the synopsis.

Empty feed status messages such as “Unable to confirm alerts,” “Alerts not
updated,” and “Check official alerts” are omitted from the card. An empty report
also adds no all-clear row. Feed coverage and source timing remain in the source
details tooltip. Bulletin validity and warning expiry checks are unchanged.

## Bulletin and alert links

Opening Official Weather while alerts are active offers the Met Office daily
bulletin first, followed by each alert's original link. Two island warnings
therefore offer three links. A single warning offers both links; with no active
alerts, the daily bulletin opens directly.

## Independent alert verification

A recent bulletin is not proof that every alert check is recent. The client
rechecks the live alert service when a snapshot is partial, contains cached or
unknown checks, or has passed any source freshness limit. Verified empty coverage
is kept separate from an incomplete saved report. These internal statuses no
longer produce a visible row when there is no warning. Source details remain
available, and incomplete checks never become an all-clear.

The updater accepts the previous published helper and alert-report versions,
including an already installed December 4 update. Rebuild and run the phone app
once after applying this revision.

## Install

Run the pinned `android-client/dashboard-cleanup-update.ps1` from the reviewed
SeaPoint project folder, run `flutter analyze`, then stop and run the phone app
once. Subsequent bulletin changes do not require a relaunch or repeated manual
refresh. No new dependency, API key or tide subscription is required.

This changes Flutter code and takes effect after rebuilding and installing the
phone app once. Weather/Marine update rows, "Saved synopsis" and the old bulletin
footer identify an older installed dashboard. The combined updater also accepts
the previous opening-refresh version and upgrades its synopsis helper safely.

The updater combines the earlier compact dashboard/advisory fixes with this
opening refresh. It accepts the reviewed base, compact, advisory and automatic
bulletin versions. It checks all eight target files before writing, backs up
originals, preserves text line endings/BOMs, rolls back failed writes, and supports
repeat installation. Existing public helpers are upgraded only from reviewed
hashes; unknown local changes stop the operation before edits.

Only new code, patch offsets and original/result hashes are public. The uploaded
app source and recorded trips remain private. The updater preserves trips,
preferences, tide caching, dependencies, signing and the UV banner's information
and colors. The earlier navigation demo is unchanged.

## Validation

Tests cover a real dashboard starting with an expired bulletin, showing a fresh
national advisory before a sleeping alert server responds, and completing a
queued resume refresh without another pull-to-refresh. Public helper tests cover
HTML identity, dates, temperatures, expiry, negative marine declarations, warning
source separation, automatic retries and request sharing. Existing UV/navigation
checks also run. PowerShell tests exercise installation, upgrades, rollback,
Unicode/CRLF preservation, repeat installation and conflicts on PowerShell 5.1/7.
Native GPS and boat navigation still require the later device/vessel check.
