import 'package:field_visits/core/di/service_locator.dart';
import 'package:field_visits/app.dart';
import 'package:field_visits/modules/visits/data/local/data_source/visit_local_data_source_impl.dart';
import 'package:field_visits/modules/visits/domain/service/visit_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('offline visit persists and syncs after signal returns', (
    tester,
  ) async {
    await initDependencies();
    final sync = sl<VisitSyncService>();
    await sync.start();
    await tester.pumpWidget(const FieldVisitsApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('networkToggle')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No signal.'), findsOneWidget);

    final shopName =
        'Integration Shop ${DateTime.now().microsecondsSinceEpoch}';
    await tester.tap(find.text('Log visit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('shopNameField')), shopName);
    await tester.tap(find.byKey(const Key('outcomeField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order placed').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();

    // Earlier runs leave visits in the database, so only look inside this
    // visit's own row.
    final tile = find.ancestor(
      of: find.text(shopName),
      matching: find.byType(ListTile),
    );
    Finder inTile(String text) =>
        find.descendant(of: tile, matching: find.text(text));

    expect(tile, findsOneWidget);
    expect(inTile('Waiting'), findsOneWidget);
    final local = await VisitLocalDataSourceImpl.open();
    expect(
      (await local.unsynced()).any((visit) => visit.shopName == shopName),
      isTrue,
    );

    await tester.tap(find.byKey(const Key('networkToggle')));
    await tester.pump();

    // Real time: the fake server is slow and fails 20% of requests, so this
    // relies on the app's own retries.
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (DateTime.now().isBefore(deadline) &&
        inTile('Synced').evaluate().isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await tester.pump();
    }
    expect(inTile('Synced'), findsOneWidget);

    await sync.dispose();
    await sl.reset();
  });
}
