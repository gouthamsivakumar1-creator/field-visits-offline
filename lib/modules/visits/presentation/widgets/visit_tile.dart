import 'package:flutter/material.dart';

import '../../domain/entities/visit.dart';
import 'sync_badge.dart';

class VisitTile extends StatelessWidget {
  const VisitTile({super.key, required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(visit.createdAt).format(context);
    final subtitle = [
      '${visit.outcome.label} · $time',
      if (visit.note.isNotEmpty) visit.note,
    ].join('\n');

    return ListTile(
      title: Text(visit.shopName),
      subtitle: Text(subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
      isThreeLine: visit.note.isNotEmpty,
      trailing: SyncBadge(visit: visit),
    );
  }
}
