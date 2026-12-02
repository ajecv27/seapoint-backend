# SeaPoint dashboard and navigation demo update

## Advisory retention and compact dashboard update

Known alerts with an explicit Met Office source-validity bound survive an
overnight cache restore, stopping at that original bound or the alert expiry,
whichever comes first. Alerts without either bound still use the six-hour
limit, and a fresh cancellation or complete no-alert report still clears them.
Transient alert timeouts and gateway failures receive up to two background
retries, two seconds apart; each request keeps its existing 12-second limit.

After the base update below, run `android-client/dashboard-cleanup-update.ps1`
from the SeaPoint project folder to remove the Weather/Marine update timestamp
rows below the photo and the “Saved report” / “Includes saved alerts” suffixes
beside known alert names. Original update times and cache/source status remain
available in the existing source details. An unknown or unavailable alert check
does not become “No alerts.” The bulletin's issue line stays in the card.

This two-file patch accepts the reviewed alert helper with or without the
optional Met Office CAP link update, before or after the compact dashboard update. It uses the same verified
backups, rollback, source hashes and repeat-installation checks as the base
installer, and preserves all other app files. Run `flutter analyze`, then stop
and run the app again from Android Studio.

## Base update

The dashboard now shows when weather and marine forecasts were updated, keeps
those original times when restoring saved data, and labels failed or old updates.
Its official weather card reads the shared Met Office feed, uses the bulletin's
actual issue/expiry times, and keeps marine cautions and the synopsis together.
Only complete live alert checks display “No alerts”; other status text is short,
with the existing source diagnostics still available in the tooltip.

The UV chip keeps its exact existing text, value and level label. Its background
and readable foreground colors follow Low (green), Moderate (yellow), High
(orange), Very high (red) and Extreme (purple). Missing UV stays neutral.

Navigation has a **Try demo** button while no trip is running. The separate demo
uses synthetic positions, supports skipped turns and a simulated GPS gap, and
cannot write to the real trip journal. It requires no tides subscription.

## Install

Run `android-client/dashboard-demo-update.ps1` from the existing SeaPoint project
folder using the supplied PowerShell command. It edits four specific Dart files
and adds five helper/demo files. It includes only new code and original/result file checksums. It requires matching
reviewed source hashes, checks
every file before editing, saves verified originals under `.seapoint-backups`,
preserves unrelated text/line endings, rolls back a failed write, and supports
repeat installation. Unexpected local changes cause it to stop before edits.

It does not replace the private app, change dependencies or signing settings,
clear preferences, change tide caching, or modify recorded trip files. After
installation run `flutter analyze`, stop the app, then run it from Android Studio.

## Validation

The complete uploaded Flutter project passed analysis and 20 tests covering the
actual dashboard, UV label/color, parallel loading, offline cache timestamps,
expired official bulletin fallback and simulation behavior. PowerShell 7.5 also
installed the patch against that complete source and reproduced the tested files.

CI runs the public helper/demo tests through
`android-client/navigation-demo/prepare_validation.py` and exercises installation,
backups and repeat installation with synthetic source fixtures on Windows
PowerShell 5.1 and PowerShell 7. Private app source and recorded trips are not
included in these fixtures or the installer. Device GPS, native map gestures and boat navigation
still need the later phone/vessel check.
