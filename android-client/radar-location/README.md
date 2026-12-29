# Radar location and community zoom

The hosted map now allows zoom to level 18, while retaining each rain source's native resolution. The initial grey marker is the dashboard's selected weather place, not the user's house or GPS location.

The Android update connects the hosted location button to Geolocator's fresh foreground location request. On opening the radar, the updated app requests a location fix; tapping the location button requests another. Permission denial, disabled location service and timeouts are reported on the map. Stale or invalid coordinates cannot replace the marker. Approximate locations retain an accuracy circle and label. Device coordinates are sent to the embedded map, not saved to the weather-place preference.

From the SeaPoint project directory in Windows PowerShell, run the pinned `android-client/radar-location-update.ps1` supplied with the release. It updates only `lib/radar_screen.dart` and `lib/radar_location.dart`, recognizes the existing screen by hash, backs up originals and restores them on installation failure. Unknown local screen edits stop the update before writing. The existing `geolocator` dependency and Android foreground location permissions used by navigation are required.

Then run `flutter analyze`, stop and run the app on the connected phone. Allow precise location for SeaPoint when Android asks. If Android only grants approximate location, the map must continue to describe it as approximate.

Validation: `radar_location_test.dart` uses a fake platform provider; `tests/browser_radar_location.py` exercises the real hosted page code with synthetic location and weather fixtures in a phone-size Chromium context. These tests do not establish GPS accuracy at a user's house. Phone acceptance: verify precise-location permission, move to a second position and tap locate, try permission denied/location service off, and zoom into a community in both observed and forecast modes.
