import 'package:flutter_test/flutter_test.dart';
import 'package:seapoint_demo/uv_banner_colors.dart';

void main() {
  test('every UV banner palette keeps readable text contrast', () {
    for (final label in [
      'Low',
      'Moderate',
      'High',
      'Very High',
      'Extreme',
      'Unknown'
    ]) {
      final colors = uvBannerColorsForLabel(label);
      final a = colors.background.computeLuminance();
      final b = colors.foreground.computeLuminance();
      final ratio = a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: label);
    }
  });
  test('existing label variants select consistent colors; unknown is not low',
      () {
    const existing = 'Very High';
    final colors = uvBannerColorsForLabel(existing);
    expect(colors.background, uvBannerColorsForLabel('very_high').background);
    expect(uvBannerColorsForLabel('Unknown').background,
        isNot(uvBannerColorsForLabel('Low').background));
  });
}
