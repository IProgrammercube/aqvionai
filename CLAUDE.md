# CLAUDE.md: Aqvion AI

Project context for Claude Code. Read this first; keep it current.

## Standing rule: update this file after every task

After each completed task, before the final reply:

1. Add an entry at the top of the **Change log** with date and time (run `date '+%Y-%m-%d %H:%M %Z'`, never guess), what was done, and **every file created, changed or deleted**.
2. Update **Feature status**, **Known issues** and **Structure** if the task changed them.
3. Record what was verified (analyze, tests, real server) and what was not.

Never write passwords, private keys or tokens in this file.

## What this project is

Aqvion AI ("DevOps Manager") is a Flutter app for managing cloud Linux servers over SSH. The user signs in, connects to a server (currently AWS EC2 with a PEM key), and controls and monitors it through a UI as well as a terminal. The goal is the same level of control as a normal SSH session.

- Dart package: `aqvionai`. Dart SDK `^3.12.2`; developed with Flutter 3.44.2.
- Platform folders: Android, iOS, macOS, Windows, Linux, web.
- Key packages: `dartssh2` (SSH, also provides SFTP), `file_picker` (choosing key files). Exact versions are in `pubspec.lock`.
- No backend, database, saved state, state-management package or router. Screens use `setState` and `Navigator.push`.

## Commands

```bash
flutter pub get
flutter run -d macos     # or an Android/iOS device id
flutter analyze
flutter test
```

## Structure

| Path | Purpose |
|---|---|
| `lib/main.dart` | `DevOpsManager` root app; opens the splash screen |
| `lib/screens/SplashScreen.dart` | 3-second splash, then login |
| `lib/screens/ServerLoginScreen.dart` | App login (hardcoded credentials, not SSH) |
| `lib/screens/terminal_screen.dart` | SSH connection and command terminal |
| `lib/screens/Dashboard/dashboard_screen.dart` | Picks web layout at width >= 900, otherwise mobile |
| `lib/screens/Dashboard/dashboard_web.dart` | Wide layout; content is a placeholder |
| `lib/screens/Dashboard/dashboard_sidebar.dart` | Wide-layout navigation menu |
| `lib/screens/Dashboard/dashboard_mobile.dart` | Mobile drawer, cards and bottom navigation |
| `lib/screens/Dashboard/add_server_screen.dart` | 3-step Add Server form with connection test |
| `lib/screens/Dashboard/terminal_screen.dart` | Empty file; the real one is `lib/screens/terminal_screen.dart` |
| `assets/` | Logo, plus a private key that must be removed (see Known issues) |
| `test/widget_test.dart` | Leftover Flutter counter test; fails |

Flow: Splash -> Login -> Dashboard -> Terminal / Add Server.

## Feature status

| Feature | Status | Notes |
|---|---|---|
| Splash, responsive dashboard shell | Done | Dashboard shows no live data |
| App login | Placeholder | Hardcoded credentials checked in the client |
| SSH connection with PEM key | Partial | Key auth only; port fixed at 22 in the terminal |
| Terminal | Partial | One `execute()` per command, no PTY: `vim`, `top` and interactive `sudo` will not work |
| Add Server | Partial | Connection test exists, but Finish does not save the server |
| Server List | Not started | Menu item does nothing |
| File Manager, upload, download | Not started | Menu items only |
| Monitoring / server activity | Not started | Menu items only |
| Docker, Kubernetes, Logs, Services, Deployments, Users & Roles, SSH Keys, Settings | Not started | Menu items only |

On mobile, only the bottom navigation's Terminal item works; the drawer items and cards have no tap handlers, and Add Server is unreachable.

## Roadmap

Requested by the user: file manager, full server activity view, SSH connectivity, file upload and download, and full SSH-like control. The order below is a suggestion.

1. **Shared SSH layer.** Move connection code out of the widgets into one service used by every feature (connect, authenticate, run command, shell, SFTP, disconnect, reconnect). Add password login and host key checking.
2. **Saved servers.** Server model, working Add Server and Server List, secrets in the platform's secure storage. Connect from the list.
3. **File Manager.** `dartssh2` SFTP: browse, upload and download with progress, create folder, rename, delete with confirmation, edit text files, permissions.
4. **Server activity.** CPU, memory, disk, network, uptime, processes, logged-in users, services and logs, read by running Linux commands over SSH.
5. **Full terminal.** Interactive PTY shell using `client.shell()` and a terminal emulator widget; multiple sessions.
6. **Later.** Docker, Kubernetes, deployments, users and roles.

## Known issues

**Security**
- `assets/aws-server.pem` is a private key committed to git (since `29023e9`), present on all remote branches, and bundled into every app build. Replace the key on the server first, then remove the file and purge it from git history. Never read out or copy its contents.
- `ServerLoginScreen.dart` hardcodes the login, shows it as hint text, and prints the entered password with `debugPrint`.
- No `onVerifyHostKey` handler is passed, so `dartssh2` accepts any host key (man-in-the-middle risk).
- `terminal_screen.dart` has a real server address as its default host.

**Terminal bugs**
- "Connected" appears before authentication has finished, so a rejected key still looks connected.
- The prompt is hardcoded as `ec2-user@ip-10-0-1-211` whatever the server.
- After `cd` and `clear` the input box is not emptied (early return). Bare `cd` does nothing, a failed `cd` shows no error, and any command starting with "cd" is treated as `cd`.
- Directory names are put into commands unquoted, so paths with spaces break.
- Output listeners call `setState` without a `mounted` check.

**Platform and tests**
- macOS `Release.entitlements` lacks `com.apple.security.network.client`, so SSH is blocked in release builds. Neither entitlements file grants user-selected file access, which the sandbox needs for the key picker.
- Web: the SSH code uses `dart:io` files and raw TCP sockets, which browsers do not support. A web version needs a backend or WebSocket proxy.
- `flutter analyze`: 8 issues (3 warnings, 5 info). `flutter test`: the only test fails because it is the template counter test.

## Conventions

- New files in `snake_case.dart`; screens in `lib/screens/`. Two older files use PascalCase; do not rename them as a side effect.
- Keep SSH and SFTP logic out of widgets in new code.
- Check `mounted` after an `await` before using `setState` or `context`; close SSH clients and sessions when done.
- Support both layouts (breakpoint 900 px).
- Colours in use: primary `0xFF4F46E5`, sidebar `0xFF1F2937`, dark background `0xFF0B1120`, light background `0xFFF5F7FA`.
- Confirm in the UI before any destructive server action.
- Commit or push only when the user asks. Main branch: `main`.

## Change log

Newest first.

### 2026-12-26 14:15 IST: Created project context file
- **Done:** Reviewed all Dart code, recorded project context, feature status, roadmap and known issues. No app code changed.
- **Files created:** `CLAUDE.md`
- **Files changed / deleted:** none
- **Verified:** ran `flutter analyze` (8 issues) and `flutter test` (1 failing, template test), both already present. App not launched; no server connection made.
