# Navigation demo components

This isolated simulator reuses SeaPoint's existing live-guidance geometry and
34-pixel navigation needle. It plays synthetic offshore positions, advances
past skipped turns, simulates a GPS outage without inventing a connected track,
and displays a clearly labelled demo summary. It does not access GPS, weather,
preferences or the real trip journal and cannot save a real trip.

The simulator UI and controls are ready for integration. A current copy of the
private Flutter app is required to wire its entry point into the Navigation tab
and check the complete app. These files do not change the existing app until
that integration is applied. Demo display tests do not replace a later real GPS
and vessel check.

`prepare_validation.py` creates an isolated `.demo-validation` Flutter project
from these public components and the shared guidance/marker helpers. CI pins
Flutter 3.44.0, runs analysis, and tests the controller and controls. The UV
palette helper selects colors from the existing level label, preserving the
caller's number, text and wording; it does not format UV data or create labels.
