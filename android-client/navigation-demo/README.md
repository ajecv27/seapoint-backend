# Navigation demo components

This isolated simulator reuses SeaPoint's existing live-guidance geometry and
34-pixel navigation needle. It plays synthetic offshore positions, advances
past skipped turns, simulates a GPS outage without inventing a connected track,
and displays a clearly labelled demo summary. It does not access GPS, weather,
preferences or the real trip journal and cannot save a real trip.

The combined `android-client/dashboard-demo-update.ps1` installer now wires its
entry point into the matching SeaPoint Navigation tab. It has been checked
against the current private app source. Demo display tests do not replace a
later real GPS and vessel check. See `../dashboard-update/README.md` for the
combined dashboard, UV styling and demo installation.

`prepare_validation.py` creates an isolated `.demo-validation` Flutter project
from these public components and the shared guidance/marker helpers. CI pins
Flutter 3.44.0, runs analysis, and tests the controller and controls. The UV
palette helper selects colors from the existing level label, preserving the
caller's number, text and wording; it does not format UV data or create labels.
