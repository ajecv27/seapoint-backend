import 'package:flutter/material.dart';

/// Colors only: the caller keeps its existing UV number, label and wording.
class UvBannerColors {
  const UvBannerColors(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

UvBannerColors uvBannerColorsForLabel(String existingLabel) {
  final key = existingLabel.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  return switch (key) {
    'low' => const UvBannerColors(Color(0xFF2E7D32), Colors.white),
    'moderate' => const UvBannerColors(Color(0xFFFFEB3B), Color(0xFF172027)),
    'high' => const UvBannerColors(Color(0xFFFB8C00), Color(0xFF172027)),
    'veryhigh' => const UvBannerColors(Color(0xFFC62828), Colors.white),
    'extreme' => const UvBannerColors(Color(0xFF7B1FA2), Colors.white),
    _ => const UvBannerColors(Color(0xFF546E7A), Colors.white),
  };
}
