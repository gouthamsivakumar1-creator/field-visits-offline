import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/visits_bloc.dart';

/// "Sync now", with a badge counting visits not yet on the server.
class SyncNowButton extends StatelessWidget {
  const SyncNowButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<VisitsBloc, VisitsState, (int, bool)>(
      selector: (state) => (state.unsyncedCount, state.isSyncing),
      builder: (context, selected) {
        final (unsynced, syncing) = selected;
        return IconButton(
          tooltip: 'Sync now',
          onPressed: syncing
              ? null
              : () =>
                    context.read<VisitsBloc>().add(const VisitsSyncRequested()),
          icon: syncing
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Badge(
                  isLabelVisible: unsynced > 0,
                  label: Text('$unsynced'),
                  child: const Icon(Icons.sync),
                ),
        );
      },
    );
  }
}
