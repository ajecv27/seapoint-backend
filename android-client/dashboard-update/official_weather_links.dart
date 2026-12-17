import 'package:flutter/material.dart';

const metOfficeBulletinUrl = 'https://www.antiguamet.com/Daily_FCast.html';

/// Keep the daily bulletin reachable alongside every active alert product.
Future<String?> selectOfficialWeatherLink(
  BuildContext context, {
  required List<String> alerts,
  required String Function(String alert) alertUrl,
}) async {
  if (alerts.isEmpty) return metOfficeBulletinUrl;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Official Weather'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Met Office bulletin'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => Navigator.pop(dialogContext, metOfficeBulletinUrl),
          ),
          for (final alert in alerts)
            ListTile(
              title: Text(alert),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => Navigator.pop(dialogContext, alertUrl(alert)),
            ),
        ],
      ),
    ),
  );
}
