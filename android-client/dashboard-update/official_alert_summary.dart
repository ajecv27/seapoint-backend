import 'package:flutter/material.dart';

/// Actual official warning text and the current bulletin's marine declaration.
/// Feed availability belongs in source details, not in the warning rows.
class OfficialAlertSummary extends StatelessWidget {
  const OfficialAlertSummary({
    super.key,
    required this.warningStatus,
    required this.hasActiveWarnings,
    required this.marineNotice,
  });

  final String warningStatus;
  final bool hasActiveWarnings;
  final String marineNotice;

  @override
  Widget build(BuildContext context) {
    final warnings = warningStatus.split(' · ').first.trim();
    final notice = marineNotice.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasActiveWarnings && warnings.isNotEmpty) ...[
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Alerts: '),
                TextSpan(text: warnings),
              ],
            ),
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
        ],
        if (notice.isNotEmpty) ...[
          Text(
            'Marine: $notice',
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: 5),
        ],
      ],
    );
  }
}
