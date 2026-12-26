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
    storage/                secure storage and the login token
    ssh/                    SSH connection, commands, known server identities, key file picker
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
docs/                       project documentation PDF (a snapshot, not updated automatically)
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
| SSH connection with PEM key | Built, awaiting owner confirmation | Key auth only. Server identity is checked and remembered on each device |
| Terminal | Partial | Redesigned; connects by hand or from a saved server; Stop button. One `execute()` per command, no PTY: `vim`, `top` and interactive `sudo` will not work |
| Add Server | Built, awaiting owner confirmation | Saves server and cloud details, plus an optional key file, to the backend, which encrypts the key |
| Server List | Built, awaiting owner confirmation | List with cloud details and key status, refresh, add, remove, and Connect, which opens the terminal with the stored key. No edit |
| File Manager, upload, download | Not started | Menu items only |
| Monitoring / server activity | Not started | Menu items only |
| Docker, Kubernetes, Logs, Services, Deployments, Users & Roles, SSH Keys, Settings | Not started | Menu items only |

The sidebar and the mobile drawer share one menu, `DashboardMenu`. Items marked "Soon" are not built and show a notice when tapped: when a feature is built, remove its tag and check its description. On mobile, the Servers card and the Servers and Terminal items in the bottom navigation also work; the other cards have no tap handlers.

## Roadmap

Requested by the user: file manager, full server activity view, SSH connectivity, file upload and download, and full SSH-like control. The order below is a suggestion.

1. **Shared SSH layer.** `core/ssh/ssh_service.dart` now connects and runs commands outside the widgets. Still needed: one shared connection per server, shell, SFTP, reconnect. Add password login.
2. **Saved servers.** Server model, working Add Server and Server List, and Connect from the list are built. Still needed: edit a server.
3. **File Manager.** `dartssh2` SFTP: browse, upload and download with progress, create folder, rename, delete with confirmation, edit text files, permissions.
4. **Server activity.** CPU, memory, disk, network, uptime, processes, logged-in users, services and logs, read by running Linux commands over SSH.
5. **Full terminal.** Interactive PTY shell using `client.shell()` and a terminal emulator widget; multiple sessions.
6. **Later.** Docker, Kubernetes, deployments, users and roles.

**Planned by the owner for later (2026-12-26), not started:** edit the Add Server form so that an admin can add a server's PEM key from the original cloud S3 bucket, with the change reflected in the app. Needs admin and user roles and server editing first. Suggested design: store only the bucket and file name, and let the backend read the key with read-only access when connecting, so a key replaced in S3 is used straight away.

- Build first: server editing, admin and user roles, and sharing servers with chosen users (today each user sees only their own).
- Admins add and edit servers, choose the PEM and decide who has access. Users connect without seeing the key.
- The bucket must be private, and the backend may only read the key files.
- Compare S3 with AWS Secrets Manager before building.
- Keep the encrypted key upload for servers whose key is not in S3.

## Open decisions for the owner

- For keys from S3: one company bucket, or each customer's own bucket and AWS account.
- Whether SSH runs directly from the app or through the backend. Through the backend, web can work, but the backend then handles server credentials and becomes a high-value target.

## Known issues

**Security**
- `assets/aws-server.pem` is a private key committed to git (since `29023e9`), present on all remote branches, and bundled into every app build. Replace the key on the server first, then remove the file and purge it from git history. Never read out or copy its contents.
- The app talks to the backend over plain HTTP by default, and private keys are sent over it when adding or connecting to a server. Use HTTPS before saving keys from another device, such as a phone.
- Server identities are trusted on first connection, so an attack during the very first connection would not be noticed. If secure storage is unavailable, identities are not remembered.
- Connecting to a saved server fetches its private key from the backend. It is held in memory only for connecting; never store or log it.

**Terminal limits**
- Each command is a separate SSH call without a PTY, so interactive programs do not work, and neither do shell shortcuts (aliases) except `ll`.
- There is no automatic reconnect. Output keeps the latest 2,000 lines. Stopping a command does not guarantee that the program on the server ends.

**Dashboard**
- Heading text on the dashboard is nearly invisible: the app theme is dark, so its default text is light, but the page and cards behind it are light.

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
- Colours in use: primary `0xFF4F46E5`, menu white with titles `0xFF4338CA`, dark background `0xFF0B1120`, light background `0xFFF5F7FA`.
- Confirm in the UI before any destructive server action.
- Commit or push only when the user asks. Main branch: `main`.

## Change log

Newest first. App only; backend entries are in the backend's `CLAUDE.md`. Older entries name the file paths used at the time.

### 2026-12-27 01:36 IST: Connect from the server list, new terminal design
- **Done:** Each saved server has a Connect button that opens the terminal and connects with its stored key. The terminal has a new design: connection form with port, status badge, fixed-width output with coloured errors, Stop (or Ctrl+C), copy, clear and disconnect; it follows a dropped connection. A server's identity is remembered on the first connection; if it changes, the connection stops until the user accepts it. Connection problems are explained in plain words. Removed the real server address that was the default host.
- **Files created:** `lib/core/ssh/known_hosts.dart`, `lib/core/storage/secure_storage.dart`, `lib/features/servers/view_model/server_key_loader.dart`, `lib/features/terminal/view/terminal_theme.dart`, `lib/features/terminal/view/terminal_widgets.dart`
- **Files changed:** `lib/core/ssh/ssh_service.dart`, `lib/core/storage/session_store.dart`; in `lib/features/servers/`: `data/server_repository.dart`, `data/servers_api.dart` and its generated file, `view/server_list_screen.dart`, `view_model/add_server_view_model.dart`; in `lib/features/terminal/`: `view/terminal_screen.dart`, `view_model/terminal_view_model.dart` and its generated file; `test/core/ssh_key_file_test.dart`, `test/features/terminal/terminal_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 27 of 27 tests pass; over real SSH to a temporary server on this Mac: commands, Stop, wrong key, unreachable port, changed identity; screens viewed in a browser with sample data at two sizes. The owner confirmed that terminal commands work on the AWS server (previous fix). **Not verified:** Connect with a stored key against the AWS server, saving identities in the macOS keychain, Android and iOS.

### 2026-12-27 01:23 IST: Fixed terminal commands failing after connecting
- **Done:** Every command failed with "Utf8Decoder is not a subtype of StreamTransformer". dartssh2 sends output as `Stream<Uint8List>`, which `transform` with a UTF-8 decoder rejects at run time; the output is now decoded with `bind`. The fault dates from the move to MVVM and was missed because the tests use a fake SSH connection. `ll` now runs as `ls -l`, since shell shortcuts do not exist without an interactive shell.
- **Files created:** `test/core/ssh_output_test.dart`
- **Files changed:** `lib/core/ssh/ssh_service.dart`, `lib/features/terminal/view_model/terminal_view_model.dart`, `test/features/terminal/terminal_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** the error was reproduced and then gone over a real SSH connection to a temporary SSH server on this Mac (output, errors, accents, 20,000 lines); `flutter analyze` has no issues; 22 of 22 tests pass. The owner's screenshot shows key login to the AWS server works. **Not verified:** commands on the AWS server after the fix; the macOS app was not rebuilt, as the owner had it open.

### 2026-12-26 21:55 IST: Completed the S3 key plan note
- **Done:** Added what to build first, who can do what, and safety points to the S3 plan in the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2026-12-26 21:21 IST: Recorded the S3 key plan
- **Done:** Added the owner's plan for admins to add PEM keys from S3 to the Roadmap, with one open decision. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2026-12-26 20:40 IST: Cloud details and SSH key saved with each server
- **Done:** Add Server now has Server, Cloud (provider, region, instance ID) and SSH key steps; the empty Advanced step is gone. The chosen key file is checked and sent to the backend, which stores it encrypted. Test connection is a button with a clear result. Server List shows cloud details and whether a key is stored. Both screens use a light design matching the menu.
- **Files created:** `lib/features/servers/view/servers_theme.dart`, `test/core/ssh_key_file_test.dart`
- **Files changed:** `lib/core/ssh/ssh_service.dart`; in `lib/features/servers/`: `data/server_repository.dart`, `data/servers_api.dart`, `model/saved_server.dart`, `view/add_server_screen.dart`, `view/server_list_screen.dart`, `view_model/add_server_view_model.dart` and their generated files; `test/features/servers/servers_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 20 of 20 tests pass; macOS builds; both screens viewed in a browser with sample data. **Not verified:** choosing and saving a key by hand in the running app, connecting to a real server, Android and iOS. A key can't be chosen in the web version.

### 2026-12-26 20:21 IST: New side menu design
- **Done:** Rebuilt the side menu from the owner's sample: light background, logo and tagline, coloured icon, title and description for each item, and Log out fixed at the bottom. The mobile drawer uses the same menu, so Add Server, Server List and Terminal now work from it. Unbuilt features have a "Soon" tag and show a notice when tapped.
- **Files created:** `test/features/dashboard/dashboard_menu_test.dart`
- **Files changed:** `lib/features/dashboard/view/dashboard_sidebar.dart`, `lib/features/dashboard/view/dashboard_mobile.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 17 of 17 tests pass; macOS builds; wide sidebar and mobile drawer viewed in a browser. **Not verified:** running on Android or iOS; the macOS app was built but not opened. The dashboard picture in the documentation PDF shows the old menu.

### 2026-12-26 20:11 IST: New login screen design
- **Done:** Rebuilt the login screen from the owner's design: dark theme, brand panel with grid, glows and feature chips, card with a purple top edge, labelled fields and a gradient Login button. Mobile shows the logo and name above the card. Login logic unchanged. The design's Inter font is not bundled, so the platform's default font is used.
- **Files created:** none
- **Files changed:** `lib/features/auth/view/server_login_screen.dart`, `test/support/test_app.dart` (new field labels), `test/features/auth/auth_test.dart` (four screen sizes, show/hide password), `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 14 of 14 tests pass; web and macOS build; wide and mobile layouts viewed in a browser; against the real backend, a correct login opened the dashboard (temporary widget test) and a wrong one showed the error (browser). **Not verified:** running on Android or iOS; the macOS app was built but not opened. The login picture in the documentation PDF shows the old design.

### 2026-12-26 18:58 IST: Project documentation PDF
- **Done:** Wrote a 9-page PDF covering what is built, how it works, every API and which ones the app uses, SSH, structure, database, security, setup, testing and next steps. No app code changed.
- **Files created:** `docs/Aqvion-AI-Documentation.pdf`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** endpoints and package versions checked against the code; status, health, login, empty list and the 400, 401 and 404 responses checked on a temporary backend; every page viewed. **Not verified:** tests were not rerun. Screenshots are from the web build made earlier the same day.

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
