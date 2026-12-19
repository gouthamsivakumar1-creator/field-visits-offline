import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/di/service_locator.dart';
import 'modules/visits/domain/service/visit_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();

  // Picks up anything left unsynced from a previous session. Not awaited, so
  // the first frame never waits on the network.
  sl<VisitSyncService>().start();

  runApp(const FieldVisitsApp());
}
