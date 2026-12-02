import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Shows a one-time "what's new" dialog after an update has installed (and
/// the app/device has restarted). The content comes from what was persisted
/// just before the install (see UpdateService.downloadAndInstall and
/// ConfigProvider.pendingUpdateVersion/pendingUpdateChangelog), since the
/// process that downloaded the update is gone by the time this runs.
Future<void> showWhatsNewDialog(
  BuildContext context, {
  required String version,
  String? changelog,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final l10n = AppLocalizations.of(dialogContext)!;
      final text = (changelog == null || changelog.trim().isEmpty)
          ? l10n.whatsNewNoChangelog
          : changelog.trim();

      return AlertDialog(
        title: Text(l10n.whatsNewTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.whatsNewMessage(version)),
              const SizedBox(height: 12),
              Text(text),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.whatsNewClose),
          ),
        ],
      );
    },
  );
}
