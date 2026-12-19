import 'package:flutter/material.dart';

import '../../domain/entities/visit.dart';

/// A small label that says where a visit is on its way to the server.
class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, label, color) = switch (visit.syncStatus) {
      SyncStatus.synced => (Icons.cloud_done, 'Synced', Colors.green.shade700),
      SyncStatus.syncing => (Icons.cloud_upload, 'Syncing', scheme.primary),
      SyncStatus.pending => (Icons.schedule, 'Waiting', scheme.outline),
      SyncStatus.failed => (Icons.cloud_off, 'Will retry', scheme.error),
    };

    return Tooltip(
      message: visit.lastError ?? label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
