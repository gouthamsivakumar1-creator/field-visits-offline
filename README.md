# Field Visits: works without signal

A small Flutter app for a field agent who visits shops all day. They log each
visit on their phone, see today's visits, and can trust that nothing is lost
when the network drops.

- **Today's visits**: newest first, each with its sync state
  (Waiting, Syncing, Synced, Will retry).
- **Log a visit**: shop name, outcome, and an optional note.
- **Offline first**: a visit is saved on the phone before anything touches the
  network. It survives app restarts and is pushed to the server in the
  background, with retries, whenever there is signal.

<!-- Screen recording: add the link here -->

## Run it

Requirements: Flutter 3.44+ (Dart 3.12+), plus an iOS simulator or Android
emulator. No accounts or secrets are needed.

```sh
flutter pub get
flutter run            # pick a simulator/emulator when asked
flutter test           # unit + bloc tests
flutter test integration_test -d <device-id>   # on a simulator/emulator; see `flutter devices`
```

### Try the offline behaviour

The server is a local stub (`VisitRemoteDataSourceFake`). It is slow (800 ms)
and fails 20% of requests even when online, so retries are easy to watch.

1. Tap the **Wi-Fi icon** in the app bar to go offline. A banner says visits
   are kept on the phone.
2. Log a few visits. Each shows **Waiting**, and the sync button's badge
   counts them.
3. Kill and reopen the app. The visits are still there, still waiting.
4. Tap the Wi-Fi icon again to go online. The visits move to **Syncing**, then
   **Synced**. Any that hit a simulated server error show **Will retry** and
   go through on their own a few seconds later.
5. **Sync now** (the sync icon) retries everything at once, skipping the
   backoff wait.

## How it works

### Sync design

| Concern | Approach |
|---|---|
| Source of truth | SQLite on the phone (`sqflite`). The UI only reads from the database, never from the network. |
| Saving | Local only, so it cannot fail for lack of signal. Sync is triggered afterwards, fire-and-forget. |
| Sync state | Stored per visit: `pending → syncing → synced`, or `failed` with attempt count, last error and next retry time. |
| Retry | Exponential backoff: 2 s, 4 s, 8 s and so on, capped at 5 min. One timer is armed for the earliest due visit. |
| When sync runs | On app start, after each new visit, when the network comes back, when a backoff timer fires, and on "Sync now". |
| Network returns | Sends everything immediately, skipping any remaining backoff. |
| Overlapping triggers | Calls made during a running pass are merged into one follow-up pass, so a visit is never uploaded twice at once. |
| App killed mid-upload | Visits left in `syncing` are reset to `pending` at startup and sent again. |
| Duplicates | Each visit gets a UUID on the phone. A real server would treat upload as an idempotent upsert on that id; the stub does. |

### Architecture

Clean Architecture with BLoC, organised by feature:

```
lib/
  core/                     shared, feature-agnostic
    clock/                  injectable "now" for testable time logic
    di/service_locator.dart get_it: app-wide singletons
    error/                  sealed Result (Ok/Err) and typed Failures
    network/                NetworkStatus + simulated toggle, NetworkCubit
    use_case/               UseCase<R, Params> base
  modules/visits/
    domain/                 pure Dart, no Flutter imports
      entities/             Visit, VisitOutcome, SyncStatus
      repository/           VisitRepository (interface)
      service/              VisitSyncService (interface)
      use_case/             LogVisit, WatchTodayVisits, SyncVisits
    data/
      local/                SQLite data source + row mapper
      api/                  remote data source interface + fake server
      repository/           VisitRepositoryImpl: exceptions -> Failures
      sync/                 VisitSyncServiceImpl: queue, backoff, timers
    presentation/
      bloc/                 VisitsBloc (+ _event, _state)
      cubit/                LogVisitCubit (+ _state)
      view/                 VisitsScreen, LogVisitScreen
      widgets/              SyncBadge, VisitTile, OfflineBanner, ...
    visits_dependencies.dart  registers singletons, builds blocs/cubits
```

- **Data flow:** View → Bloc/Cubit → Use case → Repository → Data sources.
  Blocs never call repositories directly.
- **Errors:** the repository turns exceptions into a typed `Failure`
  (Connection, Server, Storage, Unknown), returned as `Result`. Callers handle
  every case with a `switch`.
- **Bloc vs Cubit:** the visits list uses a Bloc with event transformers.
  `restartable()` applies to the subscription; `droppable()` makes "Sync now"
  ignore repeat taps while it runs. The form has one action, so a Cubit is
  enough.

### Tests

`flutter test` runs 27 tests:

- **Sync engine** (`visit_sync_service_impl_test.dart`, using `fake_async`):
  - happy path
  - failure, then automatic retry once the backoff has passed
  - backoff growth and cap
  - repeated failures without losing the visit
  - offline, then online
  - network return skips backoff
  - not-yet-due visits are skipped unless forced
  - crash recovery
  - overlapping calls never double-upload
  - a visit logged mid-sync is picked up
- **Repository:** local save, storage failure, exception-to-Failure mapping,
  and today's list updating live.
- **Use case, Bloc, Cubit:** form validation, save success and failure, sync
  triggers, and dropping repeated taps.

## What I'd do next

1. **Real connectivity:** replace the simulated toggle with `connectivity_plus`
   plus a reachability check. Connectivity alone doesn't prove internet access.
2. **Background sync:** use `workmanager` (Android) and `BGTaskScheduler`
   (iOS) so visits upload even when the app is closed.
3. **Permanent vs temporary failures:** treat 4xx responses as permanent and
   show them for the agent to fix, instead of retrying them forever. Add
   jitter to the backoff so many phones don't retry at the same moment.
4. **Photos:** store the file path locally and upload photos in a separate
   queue after the visit record, so a large image never blocks the small
   text upload.
5. **Real API and auth:** an HTTP client with timeouts and an idempotent
   `PUT /visits/{id}`.
6. **More coverage:** a SQLite test using `sqflite_common_ffi`.
7. **Edit and delete** of unsynced visits, plus a history view beyond today.

## Where I stopped

The core brief is complete, with sync/retry unit tests and an offline-to-online
device integration test.
The shop-front photo stretch was not done. The screen recording link is above.
