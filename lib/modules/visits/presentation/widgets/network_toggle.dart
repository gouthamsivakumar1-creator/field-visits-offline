import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/network_cubit.dart';

/// Demo control: switch the simulated signal on and off.
class NetworkToggle extends StatelessWidget {
  const NetworkToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final online = context.watch<NetworkCubit>().state;
    return IconButton(
      key: const Key('networkToggle'),
      tooltip: online
          ? 'Online (tap to go offline)'
          : 'Offline (tap to go online)',
      icon: Icon(online ? Icons.wifi : Icons.wifi_off),
      onPressed: context.read<NetworkCubit>().toggle,
    );
  }
}
