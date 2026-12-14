# Taskroom

Taskroom is an offline-first task manager for Android with a local Chrome demo. Create, edit, complete, reopen, and delete tasks with priorities and due dates. Search by title, combine status and priority filters, and sort by earliest due date or highest priority. The overview counts readable tasks, and the list loads 20 matching tasks at a time. Use the sun or moon button to switch between light and dark themes. Open the Calendar tab to browse tasks by due date.

> **[Download Taskroom for Android](downloads/app-release.apk?raw=true)**
>
> Signed release APK · 51.8 MB. Open the downloaded APK on your Android device to install it.

[View Android and web screenshots](#screenshots)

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

If a stored entry cannot be interpreted as a task, the repository keeps its original data, loads the other tasks, and reports how many entries it skipped. The task list and Calendar show a notice with Retry. If storage itself becomes unavailable during a refresh, the Bloc keeps displaying the last loaded tasks and shows the failure until a new load succeeds. Task counts include only the tasks the app could read.

## Android

```bash
flutter devices
flutter run -d <android-device-id>
```

Save a sample task and tap **Switch to dark mode**. Enable airplane mode, force-stop the app, and open it again. Confirm the task and theme survived and try editing the task while still offline. Pull down on the task list to reread storage.

### Signed APK for testers

Store the release keystore and its `key.properties` file outside the repository. Gradle reads `~/.local/share/taskroom/signing/key.properties` by default, or the file specified by `TASKROOM_SIGNING_PROPERTIES`. Set `storeFile` (relative to that properties file or absolute), `storePassword`, `keyAlias`, and `keyPassword`. Use the same signing key for future APK updates.

```bash
flutter build apk --release
```

The build writes the signed APK to `build/app/outputs/flutter-apk/app-release.apk`. Keep the keystore and properties file private. [Flutter Android release signing](https://docs.flutter.dev/deployment/android#sign-the-app)

## Chrome offline demo

```bash
./tool/build_web_demo.sh
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

1. Open `http://localhost:8080/` in Chrome. Use the same host and port throughout, since Chrome keeps Hive data in IndexedDB for that origin.
2. Wait for the Service Worker to activate and control the page. In DevTools Console, confirm that `document.documentElement.dataset.offlineReady` returns `"true"`. In **Application → Service Workers**, leave **Bypass for network** unchecked.
3. Save a sample task and tap **Switch to dark mode**. Close the tab, stop the local server, then reopen the same URL. Verify the task and theme survived. Edit the task and reload again with the server stopped to confirm the edit was saved offline.
4. To pick up a new build, restart the server, open the URL once to let Chrome install the new worker, then close all demo tabs and reopen. The cached build remains usable until the replacement can activate.

The build bundles CanvasKit and the app's Roboto font and generates a versioned service worker from Flutter's `precache_manifest.json`. The worker installs only after caching the app shell and build assets, and it deletes only old cache versions for its registration scope. The cache holds app files, while Hive stores tasks and appearance separately. [Flutter web initialization](https://docs.flutter.dev/platform-integration/web/initialization) · [Service worker lifecycle](https://developer.mozilla.org/en-US/docs/Web/API/Service_Worker_API/Using_Service_Workers)

## Tests

```bash
flutter analyze
flutter test
flutter test integration_test -d <android-device-id>
```

The Bloc tests exercise saved-state transitions, query combinations, sorting, pagination, refresh ordering, and failure handling. Repository tests reopen a temporary Hive box and verify that malformed entries do not block valid tasks or get deleted during recovery. Widget tests cover rendering, validation, edit prefill, retry, completion, delete confirmation, and Home and Calendar at a fractional phone width. The Android integration test boots the app using generated DI, checks task and theme persistence across a Hive reopen, then edits, completes, and deletes its test task. Run the device test on a development install.

## Screenshots

Select any screenshot to open the full-size image.

### Android light mode

| Task list | Create task | Task details | Calendar |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/task.jpeg"><img src="screenshots/task.jpeg" width="175" alt="Task list and progress in Android light mode"></a> | <a href="screenshots/addtask.jpeg"><img src="screenshots/addtask.jpeg" width="175" alt="Create task form in Android light mode"></a> | <a href="screenshots/taskdetail.jpeg"><img src="screenshots/taskdetail.jpeg" width="175" alt="Task details and completion controls in Android light mode"></a> | <a href="screenshots/calender.jpeg"><img src="screenshots/calender.jpeg" width="175" alt="Calendar and scheduled tasks in Android light mode"></a> |

### Android dark mode

| Task list | Create task | Task details | Calendar |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/dark_task.jpeg"><img src="screenshots/dark_task.jpeg" width="175" alt="Task list and progress in Android dark mode"></a> | <a href="screenshots/dark_createtask.jpeg"><img src="screenshots/dark_createtask.jpeg" width="175" alt="Create task form in Android dark mode"></a> | <a href="screenshots/dark_taskdetail.jpeg"><img src="screenshots/dark_taskdetail.jpeg" width="175" alt="Task details and completion controls in Android dark mode"></a> | <a href="screenshots/dark_calender.jpeg"><img src="screenshots/dark_calender.jpeg" width="175" alt="Calendar and scheduled tasks in Android dark mode"></a> |

### Web demo

| Task list | Create task |
| :---: | :---: |
| <a href="screenshots/web_task.png"><img src="screenshots/web_task.png" width="420" alt="Task list and progress in the web demo"></a> | <a href="screenshots/web_createtask.png"><img src="screenshots/web_createtask.png" width="420" alt="Create task form in the web demo"></a> |

| Task details | Calendar |
| :---: | :---: |
| <a href="screenshots/web_taskdetail.png"><img src="screenshots/web_taskdetail.png" width="420" alt="Task details and completion controls in the web demo"></a> | <a href="screenshots/web_calender.png"><img src="screenshots/web_calender.png" width="420" alt="Calendar and scheduled tasks in the web demo"></a> |
