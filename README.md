# Taskroom

Taskroom is an offline-first task manager for Android with a local Chrome demo. Create, edit, complete, reopen, and delete tasks with priorities and due dates. Search by title, combine status and priority filters, and sort by earliest due date or highest priority. The overview counts all saved tasks, and the list loads 20 matching tasks at a time. The **Appearance** menu offers System, Light, and Dark themes.

## Setup

Use Flutter **3.50.3** with Dart **3.14.3**. Install the Android SDK and configure an emulator or physical device for Android. The local web demo requires Chrome, Bash, and Python 3.

```bash
flutter pub get
flutter doctor
```

The pinned dependencies and generated Injectable configuration are included in the source. Regenerate the configuration after changing DI annotations.

```bash
dart run build_runner build
```

| Dependency | Purpose |
| --- | --- |
| Flutter Material | App screens, navigation, validation, and date picker |
| `flutter_bloc` | Event-based task and appearance state |
| `get_it`, `injectable`, `injectable_generator`, `build_runner` | Dependency registration and code generation |
| `hive`, `hive_flutter` | Local task and appearance storage |
| `flutter_test`, `mocktail`, `integration_test` | Widget, Bloc, repository, and device tests |

The SDK currently deprecates its Material import in favor of an external package. This assignment uses the SDK widgets, with the analyzer suppression scoped to those imports.

## Architecture

```text
lib/
  app/                          Injectable composition
  core/storage/                 Shared Hive initialization
  features/
    tasks/
      data/
        data_sources/           Hive task box
        repositories/           Hive record mapping and repository implementation
      domain/
        entities/               Task, draft, priority, and status
        repositories/           Task repository contract and failure type
        use_cases/              Task operations and draft validation
      presentation/
        bloc/                   Task events, state, and Bloc
        pages/                  List, details, and shared add/edit form
        widgets/                Shared task UI components
    theme/
      presentation/bloc/        Appearance Bloc and local preference storage
```

A route dispatches an event to the shared `TasksBloc`. The Bloc serializes events so a refresh cannot race a write. Use cases normalize and validate drafts and call the repository. The Hive repository awaits writes and returns a saved task or a user-facing failure. The Bloc then updates its saved task list and derives the visible page by searching, filtering, sorting, and taking the current page. Failed writes keep the last saved task state and leave the form available for retry. The separate `ThemeBloc` persists the selected mode in the Hive `settings` box.

Each task is keyed by its Hive ID. Due dates are stored as `YYYY-MM-DD` to preserve the chosen calendar day when the device changes time zones. Past dates are allowed so existing overdue work can be entered. A pending task becomes overdue when its due date is earlier than today's local calendar day. Editing keeps the task's status.

## Android

```bash
flutter devices
flutter run -d <android-device-id>
```

Save a sample task and choose **Dark** from **Appearance**. Enable airplane mode, force-stop the app, and open it again. Confirm the task and theme survived and try editing the task while still offline. Pull down on the list or use the refresh icon to reread storage.

## Chrome offline demo

```bash
./tool/build_web_demo.sh
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

1. Open `http://localhost:8080/` in Chrome. Use the same host and port throughout, since Chrome keeps Hive data in IndexedDB for that origin.
2. Wait for the Service Worker to activate and control the page. In DevTools Console, confirm that `document.documentElement.dataset.offlineReady` returns `"true"`. In **Application → Service Workers**, leave **Bypass for network** unchecked.
3. Save a sample task and choose **Dark**. Close the tab, stop the local server, then reopen the same URL. Verify the task and theme survived. Edit the task and reload again with the server stopped to confirm the edit was saved offline.
4. To pick up a new build, restart the server, open the URL once to let Chrome install the new worker, then close all demo tabs and reopen. The cached build remains usable until the replacement can activate.

The build bundles CanvasKit and the app's Roboto font and generates a versioned service worker from Flutter's `precache_manifest.json`. The worker installs only after caching the app shell and build assets, and it deletes only old cache versions for its registration scope. The cache holds app files, while Hive stores tasks and appearance separately. [Flutter web initialization](https://docs.flutter.dev/platform-integration/web/initialization) · [Service worker lifecycle](https://developer.mozilla.org/en-US/docs/Web/API/Service_Worker_API/Using_Service_Workers)

## Tests

```bash
flutter analyze
flutter test
flutter test integration_test -d <android-device-id>
```

The Bloc tests exercise saved-state transitions, query combinations, sorting, pagination, refresh ordering, and failure handling. Repository tests open and reopen a temporary Hive box. Widget tests cover rendering, validation, edit prefill, retry, completion, and delete confirmation. The Android integration test boots the app using generated DI, checks task and theme persistence across a Hive reopen, then edits, completes, and deletes its test task. Run the device test on a development install.

## Screenshots

These phone-sized previews were captured in Flutter's test renderer with disposable sample tasks.

| Task list | Edit form | Task details | Dark mode |
| --- | --- | --- | --- |
| [View PNG](screenshots/task-list.png) | [View PNG](screenshots/task-form.png) | [View PNG](screenshots/task-details.png) | [View PNG](screenshots/dark-mode.png) |
