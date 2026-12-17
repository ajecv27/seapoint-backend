"""Build an isolated harness from public demo modules; no private app is needed."""
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path(__file__).resolve().parent
DESTINATION = ROOT / '.demo-validation'
(DESTINATION / 'lib').mkdir(parents=True, exist_ok=True)
(DESTINATION / 'test').mkdir(exist_ok=True)
for name in ('navigation_demo_controller.dart', 'navigation_demo_screen.dart'):
    shutil.copyfile(SOURCE / name, DESTINATION / 'lib' / name)
for name in ('live_guidance.dart', 'navigation_boat_marker.dart'):
    shutil.copyfile(ROOT / 'android-client/navigation-guidance' / name, DESTINATION / 'lib' / name)
shutil.copyfile(SOURCE / 'navigation_demo_test.dart', DESTINATION / 'test/navigation_demo_test.dart')
shutil.copyfile(ROOT / 'android-client/dashboard-style/uv_banner_colors.dart', DESTINATION / 'lib/uv_banner_colors.dart')
shutil.copyfile(ROOT / 'android-client/dashboard-style/uv_banner_colors_test.dart', DESTINATION / 'test/uv_banner_colors_test.dart')
for name in ('official_weather_feed.dart', 'weather_freshness.dart',
             'official_dashboard_client.dart', 'plain_weather_synopsis.dart',
             'official_bulletin_source.dart', 'official_alert_summary.dart',
             'official_weather_links.dart'):
    shutil.copyfile(ROOT / 'android-client/dashboard-update' / name, DESTINATION / 'lib' / name)
shutil.copyfile(ROOT / 'android-client/dashboard-update/weather_feed_test.dart', DESTINATION / 'test/weather_feed_test.dart')
shutil.copyfile(ROOT / 'android-client/dashboard-update/official_dashboard_client_test.dart', DESTINATION / 'test/official_dashboard_client_test.dart')
shutil.copyfile(ROOT / 'android-client/dashboard-update/official_bulletin_source_test.dart', DESTINATION / 'test/official_bulletin_source_test.dart')
shutil.copyfile(ROOT / 'android-client/dashboard-update/official_alert_summary_test.dart', DESTINATION / 'test/official_alert_summary_test.dart')
shutil.copyfile(ROOT / 'android-client/dashboard-update/official_weather_links_test.dart', DESTINATION / 'test/official_weather_links_test.dart')
shutil.copyfile(SOURCE / 'validation_pubspec.yaml', DESTINATION / 'pubspec.yaml')
shutil.copyfile(SOURCE / 'validation_analysis_options.yaml', DESTINATION / 'analysis_options.yaml')
if (SOURCE / 'validation_pubspec.lock').exists():
    shutil.copyfile(SOURCE / 'validation_pubspec.lock', DESTINATION / 'pubspec.lock')
print(f'Prepared the isolated demo harness: {DESTINATION}')
