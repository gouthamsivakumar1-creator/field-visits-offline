import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'modules/visits/presentation/view/visits_screen.dart';

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({super.key});

  @override
  Widget build(BuildContext context) {
    // App-level cubit: the network state is shown on every screen.
    return BlocProvider(
      create: (_) => createNetworkCubit(),
      child: MaterialApp(
        title: 'Field Visits',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const VisitsScreen(),
      ),
    );
  }
}
