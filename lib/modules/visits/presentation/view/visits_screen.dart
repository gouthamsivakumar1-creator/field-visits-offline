import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../visits_dependencies.dart';
import '../bloc/visits_bloc.dart';
import '../widgets/network_toggle.dart';
import '../widgets/offline_banner.dart';
import '../widgets/sync_now_button.dart';
import '../widgets/visit_tile.dart';
import 'log_visit_screen.dart';

class VisitsScreen extends StatelessWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          createVisitsBloc()..add(const VisitsSubscriptionRequested()),
      child: const _VisitsView(),
    );
  }
}

class _VisitsView extends StatelessWidget {
  const _VisitsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's visits"),
        actions: const [SyncNowButton(), NetworkToggle()],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: BlocBuilder<VisitsBloc, VisitsState>(
              builder: (context, state) => switch (state.status) {
                VisitsStatus.loading => const Center(
                  child: CircularProgressIndicator(),
                ),
                VisitsStatus.failure => const Center(
                  child: Text('Could not read visits from the phone.'),
                ),
                VisitsStatus.success when state.visits.isEmpty =>
                  const _EmptyState(),
                VisitsStatus.success => ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: state.visits.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) => VisitTile(visit: state.visits[i]),
                ),
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(LogVisitScreen.route()),
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'No visits logged today.\nTap "Log visit" after each shop.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}
