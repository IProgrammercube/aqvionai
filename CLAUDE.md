# CLAUDE.md: Aqvion AI

Project context for Claude Code. Read this first; keep it current.

## Standing rule: update this file after every task

After each completed task, before the final reply:

1. Add an entry at the top of the **Change log** with date and time (run `date '+%Y-%m-%d %H:%M %Z'`, never guess), what was done, and **every file created, changed or deleted**.
2. Update **Feature status**, **Known issues** and **Structure** if the task changed them.
3. Record what was verified (analyze, tests, real server) and what was not.

Backend work is logged in the backend's own file, `/Users/roshansinha/Desktop/Aqvionai-backend/CLAUDE.md`, not here. If a task changes both projects, add an entry to each covering only that project's files.

Never write passwords, private keys or tokens in this file.

## What this project is

Aqvion AI ("DevOps Manager") is a Flutter app for managing cloud Linux servers over SSH. The user signs in, connects to a server (currently AWS EC2 with a PEM key), and controls and monitors it through a UI as well as a terminal. The goal is the same level of control as a normal SSH session.

- Dart package: `aqvionai`. Dart SDK `^3.12.2`; developed with Flutter 3.44.2.
- Platform folders: Android, iOS, macOS, Windows, Linux, web.
- Architecture: feature-wise MVVM (see Architecture below). Packages: `flutter_riverpod` (state and dependencies), `freezed` and `json_serializable` (models and state), `dio` and `retrofit` (backend calls), `flutter_secure_storage` (login token), `dartssh2` (SSH, also provides SFTP), `file_picker` (key files). Exact versions are in `pubspec.lock`.
- Backend: a separate Spring Boot project at `/Users/roshansinha/Desktop/Aqvionai-backend` providing login and saved servers. Its context, status and log are in its own `CLAUDE.md`.
- The app has no local database and no router package; screens use `Navigator.push`.

## Commands

```bash
flutter pub get
dart run build_runner build   # after changing a Freezed model/state or the Retrofit API
flutter run -d macos     # or an Android/iOS device id
flutter analyze
flutter test
```

The backend must be running for login. Backend address: `http://localhost:8080` by default (`http://10.0.2.2:8080` on Android, for the emulator). For a real phone, start the backend with `SERVER_ADDRESS=0.0.0.0` and run the app with `--dart-define=API_BASE_URL=http://<computer-ip>:8080`.

## Architecture (feature-wise MVVM)

Each feature has its own folder in `lib/features/`, with only the layers it needs:

```
lib/
  main.dart                 app, Riverpod scope, return to login when the session ends
  core/                     shared by several features
    network/                Dio and backend address, token interceptor, ApiException
    storage/                login token in secure storage
    ssh/                    SSH connection, commands, key file picker
    widgets/                shared UI helpers
  features/
    auth/                   login and session
    splash/                 start screen
    dashboard/              dashboard, sidebar, mobile layout
    servers/                saved servers: list, add, remove
    terminal/               SSH terminal
      model/                Freezed data classes
      data/                 Retrofit API and repository
      view_model/           Riverpod view models with Freezed state
      view/                 screens and widgets
test/
  features/<feature>/       tests by feature
  support/test_app.dart     fake backend, storage and SSH
```

`view -> view_model -> data (repository -> API) or core service`

- **view:** widgets, text controllers, form validation, navigation and dialogs. Uses `ref.watch` and calls the view model. Never calls Dio, `dartssh2`, `file_picker` or secure storage.
- **view_model:** a Riverpod `Notifier` or `AsyncNotifier`. No `BuildContext`. Check `ref.mounted` after an `await`.
- **data:** the repository turns failures into `ApiException` with `guardApiCall`. Each feature has its own Retrofit API.
- **core:** move code here only when a second feature needs it. `core` never imports from `features`.
- Between features, import only views (for navigation), view models or models; never another feature's `data`.
- Each provider sits in the same file as the class it provides; tests override those providers. No `riverpod_generator`; automatic retry is off.
- Import with `package:aqvionai/...`. File names are `snake_case.dart`.
- `*.g.dart` and `*.freezed.dart` are generated: never edit them, but do commit them.
- Never add a Dio `LogInterceptor`, and keep `toString` off for models holding passwords or tokens.

New feature: create `lib/features/<name>/`, add the layers it needs, then its tests in `test/features/<name>/`.

Flow: Splash -> Login -> Dashboard -> Terminal / Add Server.

## Feature status

| Feature | Status | Notes |
|---|---|---|
| Splash, responsive dashboard shell | Done | Dashboard shows no live data |
| App login | Built, awaiting owner confirmation | Token is kept in secure storage, so a valid login (1 hour) survives a restart. Log out is in the sidebar and mobile drawer |
| Backend | See its own `CLAUDE.md` | Login and saved servers APIs |
| SSH connection with PEM key | Partial | Key auth only; port fixed at 22 in the terminal |
| Terminal | Partial | One `execute()` per command, no PTY: `vim`, `top` and interactive `sudo` will not work |
| Add Server | Built, awaiting owner confirmation | Saves to the backend. The SSH key path is used only for the connection test and is not saved |
| Server List | Built, awaiting owner confirmation | List, refresh, add, remove. No edit, and no connecting to a server from the list yet |
| File Manager, upload, download | Not started | Menu items only |
| Monitoring / server activity | Not started | Menu items only |
| Docker, Kubernetes, Logs, Services, Deployments, Users & Roles, SSH Keys, Settings | Not started | Menu items only |

On mobile, the drawer's Servers and Log out items, the Servers card, and the Servers and Terminal items in the bottom navigation work. Other drawer items and cards have no tap handlers.

## Roadmap

Requested by the user: file manager, full server activity view, SSH connectivity, file upload and download, and full SSH-like control. The order below is a suggestion.

1. **Shared SSH layer.** `core/ssh/ssh_service.dart` now connects and runs commands outside the widgets. Still needed: one shared connection per server, shell, SFTP, reconnect. Add password login and host key checking.
2. **Saved servers.** Server model, working Add Server and Server List, secrets in the platform's secure storage. Connect from the list.
3. **File Manager.** `dartssh2` SFTP: browse, upload and download with progress, create folder, rename, delete with confirmation, edit text files, permissions.
4. **Server activity.** CPU, memory, disk, network, uptime, processes, logged-in users, services and logs, read by running Linux commands over SSH.
5. **Full terminal.** Interactive PTY shell using `client.shell()` and a terminal emulator widget; multiple sessions.
6. **Later.** Docker, Kubernetes, deployments, users and roles.

## Open decisions for the owner

- Whether SSH runs directly from the app or through the backend. Through the backend, web can work, but the backend then handles server credentials and becomes a high-value target.

## Known issues

**Security**
- `assets/aws-server.pem` is a private key committed to git (since `29023e9`), present on all remote branches, and bundled into every app build. Replace the key on the server first, then remove the file and purge it from git history. Never read out or copy its contents.
- The app talks to the backend over plain HTTP by default. Use HTTPS outside this computer.
- No `onVerifyHostKey` handler is passed, so `dartssh2` accepts any host key (man-in-the-middle risk).
- `features/terminal/view/terminal_screen.dart` has a real server address as its default host.

**Terminal limits**
- Each command is a separate SSH call without a PTY, so interactive programs do not work.
- A dropped connection is only noticed when the next command fails.

**Platform and tests**
- Web: the SSH code uses `dart:io` files and raw TCP sockets, which browsers do not support. A web version needs a backend or WebSocket proxy.
- `flutter analyze`: no issues.
- Web: secure storage there is weaker than on devices (browser storage) and needs HTTPS or `localhost`.
- macOS: the token uses the login keychain (`usesDataProtectionKeychain: false`), because the project has no Apple signing team set.

## Agent team

Project agents live in `.claude/agents/`.

| Agent | Responsible for | Writes to |
|---|---|---|
| `app-architect` | Structure, interfaces, technical decisions | `docs/architecture/` |
| `backend-engineer` | Spring Boot backend, plus the app's non-UI Dart (SSH, SFTP, metrics, storage) | `Aqvionai-backend/`, `lib/core/`, features' `model/` and `data/`, `test/` |
| `frontend-engineer` | Screens, view models, navigation | features' `view/` and `view_model/`, `test/` |
| `qa-tester` | Test plans, tests, results, owner sign-off request | `test/`, `integration_test/` |
| `vapt-security` | Security review and penetration testing | `docs/security/` |

Usual order: architect -> backend -> frontend -> tester -> VAPT -> owner confirms.

- Agents cannot ask the owner questions. The main session asks, then passes the owner's exact words back.
- A feature becomes **Done** in Feature status only after the owner confirms it.
- Tests or scans against a real server need the owner's approval first.
- Two agents must not edit the same file at the same time.
- The main session writes the change logs from the agents' reports: app work here, backend work in the backend's `CLAUDE.md`.

## Conventions

- Follow the feature-wise MVVM structure above.
- Check `mounted` after an `await` before using `setState` or `context`; close SSH clients and sessions when done.
- Support both layouts (breakpoint 900 px).
- Colours in use: primary `0xFF4F46E5`, sidebar `0xFF1F2937`, dark background `0xFF0B1120`, light background `0xFFF5F7FA`.
- Confirm in the UI before any destructive server action.
- Commit or push only when the user asks. Main branch: `main`.

## Change log

Newest first. App only; backend entries are in the backend's `CLAUDE.md`. Older entries name the file paths used at the time.

### 2026-12-26 15:34 IST: Feature-wise MVVM folders
- **Done:** Regrouped the app into `lib/core/` and `lib/features/` (auth, splash, dashboard, servers, terminal), each feature with its own MVVM layers. Split the shared backend API into one per feature, moved each provider next to its class, and split the tests by feature. Moved backend status and log entries to the backend's own `CLAUDE.md`. App behaviour unchanged.
- **Files moved** into `lib/core/` and `lib/features/`: everything previously in `lib/screens/`, `lib/view_models/`, `lib/models/`, `lib/repositories/` and `lib/services/`. Renamed `ServerLoginScreen.dart` to `server_login_screen.dart` and `SplashScreen.dart` to `splash_screen.dart`.
- **Files created:** `lib/core/network/dio_provider.dart`, `lib/features/auth/data/auth_api.dart`, `lib/features/servers/data/servers_api.dart`, `test/support/test_app.dart`, `test/features/auth/auth_test.dart`, `test/features/servers/servers_test.dart`, `test/features/terminal/terminal_test.dart`
- **Files changed:** `lib/main.dart`, `CLAUDE.md`, all five files in `.claude/agents/`
- **Files deleted:** `lib/providers.dart`, `lib/services/backend_api.dart`, `test/widget_test.dart` (all split up); `lib/screens/Dashboard/terminal_screen.dart` (unused, held only a TODO comment)
- **Verified:** `flutter analyze` has no issues; 9 of 9 tests pass; macOS, Android and web build; the macOS app starts without errors; no layer rule is broken by any import. **Not verified:** the full flow was not repeated live against the backend after the move; SSH to a real server, and running on Android or iOS.

### 2026-12-26 15:28 IST: Moved the app to MVVM
- **Done:** Restructured the app into views, view models, repositories and services, using Riverpod, Freezed, Dio, Retrofit and secure storage. Login now survives a restart while valid; added Log out. SSH code moved out of the screens. Terminal fixes made on the way: "Connected" only after the key is accepted, real prompt, input clears, safe directory names, `cd` errors shown. Upgraded `file_picker` 5.5.0 to 13.6.3 because the old one broke Android builds, and added the macOS file permission it needs. Turned off Android backup so stored tokens are not copied.
- **Files created:** `lib/providers.dart`, `lib/models/auth.dart`, `lib/services/` (`api_exception`, `auth_interceptor`, `backend_api`, `session_store`, `ssh_service`), `lib/repositories/` (`auth_repository`, `server_repository`), `lib/view_models/` (`session`, `login`, `server_list`, `add_server`, `terminal` `_view_model.dart`), `lib/screens/messages.dart`, and generated `*.g.dart` / `*.freezed.dart` files
- **Files changed:** `lib/main.dart`, `lib/models/saved_server.dart`, `lib/screens/` (`SplashScreen`, `ServerLoginScreen`, `terminal_screen`), `lib/screens/Dashboard/` (`add_server_screen`, `server_list_screen`, `dashboard_sidebar`, `dashboard_mobile`), `test/widget_test.dart`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `android/app/src/main/AndroidManifest.xml`, `macos/Runner/*.entitlements`, generated plugin files for macOS, Windows and Linux, `CLAUDE.md`, `.claude/agents/backend-engineer.md`, `.claude/agents/frontend-engineer.md`
- **Files deleted:** `lib/services/api_client.dart`, `lib/screens/api_error_handler.dart`, `test/api_client_test.dart` (replaced)
- **Verified:** 9 of 9 tests pass; macOS, Android and web builds compile; a temporary macOS probe confirmed login, keychain save/restore/logout and server create/list/delete against the real backend; the macOS app starts without errors. **Not verified:** SSH to a real server, the key picker on a device, and running on Android or iOS.

### 2026-12-26 15:04 IST: Connected the Flutter app to the backend
- **Done:** Login, Add Server and Server List use the backend. Removed the hardcoded login and the password logging. Made Servers reachable on mobile. Expired sessions return to login. The backend accepts calls from web pages on `localhost`. Allowed network access in macOS release builds. SSH code unchanged.
- **Files created:** `lib/services/api_client.dart`, `lib/models/saved_server.dart`, `lib/screens/api_error_handler.dart`, `lib/screens/Dashboard/server_list_screen.dart`, `test/api_client_test.dart`
- **Files changed:** `lib/screens/ServerLoginScreen.dart`, `lib/screens/Dashboard/add_server_screen.dart`, `lib/screens/Dashboard/dashboard_sidebar.dart`, `lib/screens/Dashboard/dashboard_mobile.dart`, `macos/Runner/Release.entitlements`, `pubspec.yaml`, `pubspec.lock`, `test/widget_test.dart` (template test replaced), `CLAUDE.md`
- **Files deleted:** none
- **Verified:** 9 of 9 Flutter tests and 10 of 10 backend tests pass; the web build, backend and MySQL were used together to log in, reject a bad host, and add, list and remove a server; macOS debug build compiles. **Not verified:** running on macOS, Android or iOS.

### 2026-12-26 14:28 IST: Created five project agents
- **Done:** Added agents for architecture, backend, frontend, testing with owner confirmation, and VAPT. Added the Agent team section. No app code changed.
- **Files created:** `.claude/agents/app-architect.md`, `.claude/agents/backend-engineer.md`, `.claude/agents/frontend-engineer.md`, `.claude/agents/qa-tester.md`, `.claude/agents/vapt-security.md`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** agent file headers checked. The agents have not been run yet.

### 2026-12-26 14:15 IST: Created project context file
- **Done:** Reviewed all Dart code, recorded project context, feature status, roadmap and known issues. No app code changed.
- **Files created:** `CLAUDE.md`
- **Files changed / deleted:** none
- **Verified:** ran `flutter analyze` (8 issues) and `flutter test` (1 failing, template test), both already present. App not launched; no server connection made.
