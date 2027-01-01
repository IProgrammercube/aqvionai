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
- Architecture: feature-wise MVVM (see Architecture below). Packages: `flutter_riverpod` (state and dependencies), `freezed` and `json_serializable` (models and state), `dio` and `retrofit` (backend calls), `flutter_secure_storage` (login token), `shared_preferences` (known server identities), `dartssh2` (SSH and SFTP), `xterm` (terminal screen), `file_picker` (key files, upload, download), `url_launcher` (opens the payment page). Exact versions are in `pubspec.lock`.
- Backend: a separate Spring Boot project at `/Users/roshansinha/Desktop/Aqvionai-backend` providing registration, login, saved servers and a web admin panel. Its context, status and log are in its own `CLAUDE.md`.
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
    network/                Dio and backend address, token interceptor, ApiException, opening the browser
    storage/                login token in secure storage, files on the user's device
    ssh/                    SSH connection, shell, commands, files (SFTP), jobs that go on without a connection, known server identities, key file picker
    widgets/                shared UI helpers
  features/
    auth/                   login and session
    splash/                 start screen
    dashboard/              dashboard, sidebar, mobile layout
    servers/                saved servers: list, add, remove; server picker and tabs
    files/                  file manager and cron jobs
    activity/               live server activity and processes
    services/               services and logs of a server
    installer/              installs and uninstalls software on a server
    terminal/               SSH terminal
    access/                 requests of users for access to servers, bell and approval
    connections/            Git, JFrog, registries and Jenkins user for configuring Jenkins
    docker/                 containers of a server and Simple Deploy
    build/                  Build from Git: checks code, builds, tests and pushes an image. Multiple Services (files `stack_*`): the same for several services that run together
    billing/                plan and payment: Plan & Billing, reminder on the dashboard
    team/                   users and roles of an organisation
    profile/                profile of the signed-in user, with subscription and payment history
    workspace/              keeps the server screens open and switches between them
      model/                Freezed data classes
      data/                 Retrofit API and repository
      view_model/           Riverpod view models with Freezed state
      view/                 screens and widgets
docs/                       project documentation PDF (a snapshot, not updated automatically), study notes and demo notes for the owner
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

A screen that works on servers uses `ServerTabs` (`servers/view/server_tabs.dart`) for its tabs, `connectToServer` to connect and `ServerConnectingView` until connected. Quote every path or name in a server command with `shellQuote`. Use `RootShell` for commands that need root.

Server screens are not pushed on the app's navigator. Add the screen to `WorkKind`, `WorkspaceHost` and `WorkspaceBar`, and open it with `openWindow`, or with `workspaceProvider` when the server is known. Each has its own navigator and stays alive while hidden, until its last tab is closed.

Flow: Splash -> Login -> Dashboard -> Terminal / File Manager / Server Activity / Services & Logs / Package Installer / Docker / Add Server / Users & Roles.

## Feature status

| Feature | Status | Notes |
|---|---|---|
| Splash, responsive dashboard shell | Done | Dashboard shows no live data |
| Dashboard header | Built, awaiting owner confirmation | Name, email, company, account type (Free trial, Enterprise, or No limits for accounts without a plan) and the days left of a trial |
| App login | Built, awaiting owner confirmation | Token is kept in secure storage, so a valid login (1 hour) survives a restart, except in macOS development builds. Log out is in the sidebar and mobile drawer |
| Free trial and Enterprise registration | Built, awaiting owner confirmation | One light page, opened from the login screen, where the user chooses Free trial or Company. Terms and Disclaimer can be read and must both be accepted. The backend creates the account and says whether the email address must be confirmed; for now it need not be, as the owner postponed email (2026-12-30). A company goes through three steps: details, email code (only a design, with Skip) and a plan: Alpha, Beta or Gamma. It must then be approved in the web admin panel. Login works with username or email. After the trial ends, connecting is refused, also with a hand-entered server. |
| Backend | See its own `CLAUDE.md` | Login and saved servers APIs |
| SSH connection with PEM key | Done | Owner confirmed on the AWS server, by hand and with a stored key (2026-12-27). Key auth only. Server identity is checked and remembered on each device |
| Terminal | Done | Owner confirmed (2026-12-27). Interactive shell with a PTY, so `vi`, `top`, `sudo` and colours work. Right-click menu with copy, paste, select all and clear (new, awaiting owner confirmation). Tabs, each with its own connection to a saved or hand-entered server |
| Add Server | Built, awaiting owner confirmation | Saves server and cloud details, plus an optional key file, to the backend, which encrypts the key |
| Server List | Built, awaiting owner confirmation | Cards, up to three in a row, with server, cloud and key details; refresh, add, remove, and Connect, Files, Activity and Services & Logs, which use the stored key. No edit |
| File Manager | Built, awaiting owner confirmation | Choose a server, then browse in tabs: folder tree, disk space, view and edit text files (up to 1 MB), new folder, file and script, rename, move, upload, upload and extract a zip, extract, download, folder as zip, delete, and the user's cron jobs. No permissions or search |
| Server Activity | Built, awaiting owner confirmation | Choose a server, then see it live in tabs: CPU (also per core), memory, swap, disks, network and disk speed, charts of the last 5 minutes, and processes with sort, search, Stop and Force stop. Can be paused; updates every 2, 5 or 10 seconds. |
| Services & Logs | Done | Owner confirmed on the AWS server, which runs Red Hat Enterprise Linux 9 (2026-12-29). Choose a server, then see its services in tabs, failed ones first, updated every 5 seconds: filter, search, start, stop and restart. Live log of each service or the whole server, with search, errors only, copy and download, and the own log files of nginx, Apache, MySQL, MariaDB and Redis |
| Package Installer | Built, awaiting owner confirmation | Choose a server, then install or uninstall Docker, Podman, Java, Jenkins, Node.js, Git, Nginx, MariaDB, PostgreSQL and Redis, with live steps and output. Checks system, rights, disk and memory first; can add 2 GB of swap on a chosen disk, free up disk space, choose a version (Docker, Java), choose a disk and folder (Docker's data, Java, Node.js) or run the user's own script. Sets `JAVA_HOME` and `PATH` for Java and shows where. Jenkins is new; the owner's screenshot shows Docker 29 and Java 21 installed on the Red Hat server (2026-12-31). A job runs on the server by itself, so it survives a lost connection. New, under the heading Tools: Python with pip, Zip and Unzip, Vim, Nano, curl, Wget, Maven, Ansible, jq, tmux, rsync and tree |
| Docker | Built, awaiting owner confirmation | Menu item with a submenu; Simple Deploy and Build from Git work, Images is marked Soon. Choose a server, then see its containers in tabs, those not working first with the reason in plain words, with version, ports, CPU and memory, updated every 8 seconds: live log with search, start, stop, restart. Stopped ones have their own list, with Delete for each and for all. Simple Deploy runs an image by name, version and ports, with optional settings, a folder to keep and a port only for the server itself. The app says when logins are saved and lists them by username, also before an image is entered and in Update. The one that fits the image is chosen, or the user picks another one. If the registry refuses it, or a private image has none, the page asks for the details, goes on with the same deployment, and saves the login once it has worked. It shows live steps and the address. An update uses the login of the first time. Update changes the version and whether other computers can reach the port; if the new one fails, the earlier one comes back |
| Switching between server screens | Done | Owner confirmed (2026-12-29). Terminal, File Manager, Server Activity, Services & Logs, Package Installer and Docker stay open and connected while the user does something else. A bar at the bottom switches between them and Home. Back keeps a screen open; closing its last tab closes it. Logging out asks first |
| Users & Roles | Built, awaiting owner confirmation | For companies only. The admin (who registered the company) and sub-admins see the organisation's users in a table with role, servers and date added, with figures and search, and add or remove them. A click on a user opens a page with details, servers they can connect to, and their requests, which can be decided there. Roles: Sub-admin, Platform Engineer, Read-write User. Only the admin can add or remove sub-admins. Servers belong to the organisation: admin and sub-admins add and remove them, the others see them and need approval to connect. No editing, groups or password change |
| Access requests | Built, awaiting owner confirmation | A Platform Engineer or Read-write User sees the servers but can't connect. They ask with server name, project name and reason. Admin and sub-admins see a bell with the number waiting in the dashboard header (checked every 30 seconds), and approve, disapprove or take access away again. The user has a bell too, which counts new decisions and opens My requests; an open Server List then updates itself. Direct SSH is hidden from a user until one server is approved. Accounts without a company role, such as the owner's `admin` and free trials, are not affected |
| Plan & Billing | Built, awaiting owner confirmation | Menu item with the current plan, plans to pay for and past payments. Razorpay's page opens in the browser; the app waits, and the backend decides whether the payment arrived. The page in the browser has a button back to the app (`aqvionai://payment`, macOS only). A company can pay right after registering, which also approves it, or pay later. The dashboard reminds in the last 7 days; when a plan has ended, Plan & Billing opens once after login. Only the company's admin or a single user pays. `admin` is never asked. Test payments only. Once the payment has arrived, the app says "Payment successful" on whatever screen the user is (owner's wish) |
| My Profile | Built, awaiting owner confirmation | Opens from the name in the dashboard header or the menu: banner with name and role, plan, time left, servers in use, account details, what the role allows, subscription with a button to pay or renew, and payment history. Only whoever pays sees the payments. Nothing can be edited |
| Jenkins & Connections | Configure Jenkins with Git confirmed by the owner on a real server (2026-12-31); the rest built, awaiting owner confirmation | Several named logins each for Git, JFrog, Docker registry and Quay, and one Jenkins user. The backend stores them, passwords and tokens encrypted. Test connection works for Git (GitHub, GitLab, Bitbucket), JFrog in the cloud (`*.jfrog.io`), Docker registries (Docker Hub, GitHub, GitLab, Quay) and quay.io; own servers can only be saved. A green tick means saved, not tested. Configure Jenkins sets up an installed Jenkins on a chosen server: user, plugins, the ticked logins, variables and a first job, after a question that shows a new password once. It can be repeated; existing users, jobs and plugins stay. Update password gives the Jenkins user on a chosen server a new password, tests it and signs out whoever used the old one. For admins and sub-admins, and accounts without a role |
| Docker: Build from Git | Done | Owner confirmed (2027-01-02): "Testing is Worked Properly". Choose a server, then four pages in tabs. Code: Git login by username, another one, or none for public repositories; address, branch (empty for the main one), folder. Check: kind of program, port, passwords in the code, and the Dockerfile; if there is none, the app suggests one for Java, Node.js, Python, Go, .NET or ready web files, which can be edited and saved to Git after a question. Image: registry login, image, version, port, test before pushing. Build: live steps on the server, which go on without a connection. Then Deploy it now opens Simple Deploy filled in, or Update if the image already runs there. New, awaiting owner confirmation: "Deploy it after pushing" on the page Image, off by default, with the server port; "Skip deploying" while it builds. Also new: the page Check shows the project's folders and files, with Refresh, which gets the newest ones from Git and marks what was added. While it builds or deploys, the commands of each step are shown next to it, each with a short explanation, for reading only; the page Image shows them before the start. The result of the test is shown with its output. If deploying was not ticked, the app asks once more after the test, with Yes, deploy and Not now. It looks first at what already runs: then it asks only whether to update that, without a port, and says so once the version is deployed |
| Docker: Multiple Services | Built, awaiting owner confirmation | For a project with 2 to 8 services. Choose a server, then five pages in tabs. Services: project name, how many, name and optional folder of each (empty: found by the name), Git login, address, branch. Check: what was found in each, possible passwords, Dockerfile, or a suggested one that can be edited. Images: one registry login, and an own repository and version for each service; one can also be taken from the registry without building. Run: database (MySQL, MariaDB, PostgreSQL or none) filled in from the code, Redis if needed, ports and settings of each, and the Compose file, which the app writes, for reading; it can be added at GitHub in the browser, or saved to Git. Build: builds all, tests them together, pushes, deploys, with steps and commands. Then it shows the server, the folder and an address for each with Open. Without any server port it asks before starting, and "Enter server ports" adds them later without building again. Without "Deploy them after pushing", it asks afterwards. Groups on the server are listed with Start, Stop and Remove; deleting the data is a separate choice |
| Docker: Images; Kubernetes, Deployments, SSH Keys, Settings | Not started | Menu items only |

The sidebar and the mobile drawer share one menu, `DashboardMenu`. Items marked "Soon" are not built and show a notice when tapped: when a feature is built, remove its tag and check its description. On mobile, the Servers, Docker, Activity, Files, Logs and Services cards and the Servers and Terminal items in the bottom navigation also work; the other cards have no tap handlers.

## Roadmap

Requested by the user: file manager, full server activity view, SSH connectivity, file upload and download, and full SSH-like control. The order below is a suggestion.

1. **Shared SSH layer.** `core/ssh/ssh_service.dart` provides connections, shells, commands and SFTP. Still needed: one shared connection per server, automatic reconnect. Add password login.
2. **Saved servers.** Server model, working Add Server and Server List, and Connect from the list are built. Still needed: edit a server.
3. **File Manager.** Built. Still needed: permissions, search, and changing files that need `sudo`.
4. **Server activity.** Built: CPU, memory, disk, network, uptime, processes, services and logs. Still needed: live values on the dashboard.
5. **Full terminal.** Built: interactive shell and tabs.
6. **Docker.** Containers, Simple Deploy, Build from Git and Multiple Services are built. Build from Git gets the code with the saved Git login, uses its Dockerfile or suggests one that can be edited, checks it, builds the image, pushes it to Quay and opens Simple Deploy filled in.
7. **Later.** Images, Kubernetes, deployments.

**Planned by the owner (2026-12-30): companies, roles, trials and a web panel.** Built: registration, trial, approval of companies and a first web admin panel (`http://localhost:8080/admin`, in the backend project).

- One app and one login form for everyone. Registration from the login screen, as a free-trial user or as a company (Enterprise).
- The owner's side ("mentor" role) registers and controls organisations. Each has an admin and a sub-admin, who add users, groups, servers and keys. Users see only the servers of their groups and can't add servers.
- Entering an IP and an own PEM key by hand in the terminal stays available to every user.
- Free-trial users add their own servers and keys, as today. The trial expires, then asks for an upgrade.
- Later, a separate web panel, on the same backend, for the owner's side to control organisations, users, trials and expiry.
- Suggested, not decided: shared servers connect through the backend, so users never receive the key; a 14-day trial; companies approved by hand; the owner's side never sees customers' keys. The backend needs HTTPS and a way to send email before registration opens.

**Planned by the owner for later (2026-12-26), not started:** edit the Add Server form so that an admin can add a server's PEM key from the original cloud S3 bucket, with the change reflected in the app. Needs admin and user roles and server editing first. Suggested design: store only the bucket and file name, and let the backend read the key with read-only access when connecting, so a key replaced in S3 is used straight away.

- Build first: server editing, admin and user roles, and sharing servers with chosen users (today each user sees only their own).
- Admins add and edit servers, choose the PEM and decide who has access. Users connect without seeing the key.
- The bucket must be private, and the backend may only read the key files.
- Compare S3 with AWS Secrets Manager before building.
- Keep the encrypted key upload for servers whose key is not in S3.

**Asked for by the owner (2026-12-30): payment with Razorpay.** The backend creates the payment and checks Razorpay's confirmation itself, never trust the app's word for it. Razorpay's Flutter package supports only Android and iOS, so the payment page opens in the browser.

- Built on 2026-12-31 for test payments, in the browser. The owner has entered the test keys in the backend's `.env`.
- Wanted by the owner: the payment page opens in the browser and leads back to the desktop app; payment is offered after registration and when a trial ends; a place in the app to see and pay the subscription at any time. Demo only for now, without real money.
- Built as suggested, not confirmed by the owner: "Pay now" or later after registration; paying approves a company; only its admin pays; 3 extra days for paid companies; plan Solo at ₹1 for single users; test keys only.

**Asked for by the owner (2026-12-31): Jenkins and saved credentials.** Users install and configure Jenkins on their server from the app. They enter the logins of Git, JFrog, Docker registry and Quay and the desired Jenkins user once; the app uses them to configure Jenkins, and later to update them everywhere. Saving, testing and configuring one server at a time are built.

- Installing Jenkins with the Package Installer is built (2026-12-31).
- Suggested, not confirmed: store secrets encrypted in the backend, never show them again, only replace them (the app fetches them only for Configure Jenkins); only admins and sub-admins change them; keep a record of their use; a first job from a template.
- Before customers enter real tokens from other devices: HTTPS. Jenkins keeps its own copy of each secret, which its admins can get at.

**Chosen by the owner as next (2027-01-01): Build from Git.** Built as follows, first the pages, then the logic (2027-01-01).

1. Docker, Build from Git, choose the server.
2. Connect to Git: a saved login is used; otherwise ask for provider, address, username and token, with Test connection (owner's wish). Suggested: public repositories need no token, and saving the login is optional.
3. Choose the branch and folder, then scan: language, port, Dockerfile, passwords in the code.
4. A Dockerfile that is there is used unchanged. Otherwise the app suggests one that can be edited; saving it to Git is a separate button.
5. Enter the version, then build on the server, test the image by starting it once, push it to Quay and clean up, with live steps. If a step fails, stop and say why; running containers are not touched.
6. "Deploy it now" opens Simple Deploy, filled in.

- Needed: Docker on the server, a saved Quay login whose robot account has Write permission, and a repository for testing.
- For testing: `/Users/roshansinha/Desktop/test-project`, a Java 21 Spring Boot program (Maven, port 8080) with login, registration and Hello World pages, without a Dockerfile on purpose. The owner pushes it to GitHub and then gives the address.
- Its branch `userservice` (2027-01-02, pushed by the owner) is for trying Multiple Services: `login-service/` and `registration-service/`, each with its own page and Dockerfile, and a shared MySQL database `users`. Suggested server ports: 8087 and 8086, as 8085 is used by the owner's first container. It has no Compose file on purpose, as the app writes it.

**Asked for by the owner (2027-01-02), partly built: learning in Build from Git.** Built on the same day: commands with explanations during building and deploying. Not built: the picture of the way, what to do if a step fails, copy buttons and turning it off. A better page on which users also learn the commands for build, test, push and pull.

- Shown: a picture of the way from GitHub over the server and Quay to the running program; for each step what happens, the command with the user's own names and a copy button, its words explained, and what to do if it fails. "Show explanations" turns it off.
- Never show a token in a command.

**Asked for by the owner (2027-01-01) as a note, partly built: Docker Compose.** On 2027-01-02 the owner decided that users don't give a YAML file: the app asks how many services there are, their names and a repository for each, and writes the file itself. That is Multiple Services. Giving an own YAML file, samples and ready images only are not built. The original note: a further option in the Docker menu, next to Simple Deploy, for several containers that belong together. The user gives a YAML file, and services that depend on others, such as an app on its database, start together and can reach each other.

- Simple Deploy stays as it is, for one image with its port.
- Compose gives the services a shared network, so the app reaches the database by its service name, such as `db`, and gets name, user and password of the database as settings.
- Suggested, not decided: paste, upload or edit the YAML, or start from a sample such as app with MySQL; check it with `docker compose config` before starting; ask for passwords separately and keep them in a file readable only by root, not in the YAML; use the saved Quay or Docker login; wait until the database is ready (`healthcheck` with `depends_on`); keep its data in a volume; don't open the database's port to other computers.
- Suggested: show the containers of one file as a group, with start, stop, update, logs and remove for all of them. Removing keeps the data unless the user decides otherwise.
- Needed: the Compose plugin on the server. The Package Installer adds it with Docker, ticked by default, but not on Amazon Linux, where another way must be found.
- Design shown to the owner (2027-01-01), who asked to note it, not to build it yet. One page with these parts:
  1. YAML file: start from a sample (App + MySQL, App + PostgreSQL, App + MySQL + Redis, WordPress), upload or paste; name of the group; Check file.
  2. What the app found: each container with its image, the order of starting, ports open to others or only inside the group, and whether a saved registry login is used. Warn about an open database port and about files that give a container full control of the server.
  3. Passwords and settings that the file asks for, such as `DB_PASSWORD`, typed or created by the app; then Deploy.
  4. The group with its containers: state, port, CPU and memory; Open, Logs, Change, Restart, Stop, Remove. Deleting the data is a separate choice.
- The first version uses ready images only; building from code belongs to Build from Git.
- Discussed (2027-01-01): Docker Compose gets its own item in the Docker menu, separate from Simple Deploy. The container list in Simple Deploy shows the containers of both.
- Suggested, not confirmed: mark containers with their group, warn before stopping or removing one of a group, and make changes only through the group; "Update values" for version, port and settings in simple fields, next to editing the YAML; show what will change before deploying again; keep the earlier file to go back to.

**Decided by the owner (2027-01-01): Docker and Kubernetes stay separate**, in the menu and in the work. Docker comes first. Helm charts, values files and Helmfile belong to Kubernetes, which is planned later and needs access to a cluster, not only SSH.

**Wanted by the owner as next (2027-01-02), not started: Kubernetes.** For users who have images in a registry and Helm charts. The owner asked for options and a UI first and was shown a drawing.

- Suggested, not decided: the app works through `kubectl` and `helm` on a server it reaches over SSH, so nothing new is needed in the app. The cluster is either installed there by the app (k3s, a small Kubernetes for one server) or already exists, such as EKS.
- Suggested menu: Overview (apps, pods, problems in plain words, logs, copies, going back), Deploy App (image to running app, the app writes the files), Helm Charts (own chart from Git, a public one, or one made by the app; values in fields and as a file; check before deploying), Cluster (install or connect, namespaces).
- Suggested order: cluster and overview, then Deploy App with Helm, then own charts from Git.
- To check first: whether the owner's server has enough CPU and memory next to its containers.

**Decided by the owner (2027-01-02):** for security, the Dockerfile is added by hand at GitHub, with a pull request. So a Git token needs only the right to read. "Save it to Git" stays as a second way; whether to remove it is not decided.

**For later, named "git" by the owner (2027-01-02):** saving the Dockerfile from Build from Git to their GitHub project `test-project` fails with "This login may read the repository, but not write to it". Worked on the same day: the app now shows GitHub's own reason, and "Copy and add at GitHub" saves the file without a token. The owner's screenshot shows the Dockerfile in the repository (2027-01-02); which way they added it is not known.

- Likely reason: the saved GitHub token has no right to write. It needs Contents, Read and write, for this repository (fine-grained), or `repo` (classic). Not checked.
- The build works without it. The file can also be added by hand at GitHub.
- Seen on the way: the owner changed `EXPOSE` to the server port, 8085, while the program listens on 8080. Since then the app finds the real port by itself; see the change log.

**Points still to discuss or check with the owner (2026-12-31):**

- What comes next: Kubernetes, as the owner said on 2027-01-02. Playbook is still open. Suggested afterwards: Domain & HTTPS, Images, Kubernetes.
- To check on the real server: the container lists, opening the container in the browser after Update, and Update password for Jenkins.
- Before customers use it: a private repository for the backend, whose code is only on the owner's Mac; HTTPS; real email and payments; a lawyer's check of the Terms.

**Asked for by the owner (2026-12-31) as a note, not started: Playbook.** One button installs Docker, Java, Jenkins and Git on a server, one after the other.

- All four can already be installed one at a time with the Package Installer, so a playbook can use its scripts.
- Suggested, not decided: check disk, memory and ports for all of them before starting; the order Git, Java, Docker, Jenkins; skip what is already there; one list of live steps; if one fails, stop, say which, and continue from there at the next try; run on the server as one job, so it survives a lost connection.
- Suggested for later: Configure Jenkins as a last step, own playbooks made from the list of programs, and several servers at once.
- When to build it, before or after Build from Git, is not decided.

**Noted at the owner's request (2026-12-31), not started: Domain & HTTPS for containers.** Nginx on the server connects a name, such as `shop.company.com`, to the port of a container, so one server and one public IP can serve several apps without port numbers.

- Suggested: the user chooses a container, enters the name and presses a button. The app writes the rule in `/etc/nginx/conf.d/`, passes on the name and address of the visitor, checks it with `nginx -t` and reloads. Then it gets a free certificate from Let's Encrypt and renews it.
- On Red Hat, SELinux must allow it once: `setsebool -P httpd_can_network_connect 1`.
- The user does this themself: the domain, a DNS record of type A to the server's public IP (at AWS an Elastic IP, as the normal one can change), and ports 80 and 443 in the security group.
- Company standard: only 80 and 443 open to everyone; containers and databases reachable only from the server, so "Other computers can reach the port" stays off; Jenkins and SSH only from known addresses; fixed versions instead of `latest`.
- Suggested order: after Build from Git. Whether the owner has a domain for testing is not known.
- Wanted by the owner for later (2027-01-02): open a service as server address and name, such as `http://<server-ip>/test-project/`, also without a domain. Suggested: an optional name in the Deploy form; the app writes a `location` rule for Nginx (on Red Hat in `/etc/nginx/default.d/`), checks it with `nginx -t` and reloads, and removes it with the container. Programs that expect to be at the top of the address need a domain instead. The steps by hand were given to the owner; not tried on a server.

**Decided by the owner (2026-12-30):** the account `admin` in the app is the ultimate user: it keeps every option, and no approval or role rule applies to it. Everything for organisations goes in the Flutter app; they get no access to the web panel, which may be considered later.

## Open decisions for the owner

- How long an approved company may use the app without paying. Now there is no end.
- Prices and benefits of Alpha, Beta and Gamma: those in `auth/view/company_steps.dart` are samples. For testing, the owner set ₹2, ₹3 and ₹5 a month (2026-12-30).
- For keys from S3: one company bucket, or each customer's own bucket and AWS account.
- Whether SSH runs directly from the app or through the backend. Through the backend, web can work, but the backend then handles server credentials and becomes a high-value target.

## Known issues

**Security**
- The GitHub repository `IProgrammercube/aqvionai` is public, and so is this file. The owner plans to make it private once the project is complete (2026-12-30).
- `assets/aws-server.pem`, an old private key, is no longer in the latest version of `claudwork`, but is still in git history (`29023e9`), and a file of that name is still in the other four branches on GitHub. The owner says its server no longer exists (2026-12-30), so replacing the key there is not needed. To confirm: no other server uses the same key. Purging it from history needs the owner's clear yes. Never read out or copy its contents. `.gitignore` skips `.pem` files but has no rule for `.env` files yet. Builds made before the removal still contain the key: run `flutter clean`.
- The app talks to the backend over plain HTTP by default, and private keys are sent over it when adding or connecting to a server. Use HTTPS before saving keys from another device, such as a phone.
- Server identities are trusted on first connection, so an attack during the very first connection would not be noticed. Identities are public and kept in the app's settings, not in secure storage.
- Connecting to a saved server fetches its private key from the backend. It is held in memory only for connecting; never store or log it.

**Registration**
- Email addresses are not checked until the owner has entered the Microsoft 365 settings in the backend's `.env`. Do this before giving the app to customers. The Terms already say that the trial starts after confirming the email.
- The plans' prices and limits are samples. The registration page has its own copy in `company_steps.dart`; what is charged comes from the backend. Paid plans limit servers, not users. Groups, a record of all actions and support are named there but don't exist yet.
- The email code step can only be skipped, as no codes are sent.
- Platform Engineer and Read-write User have the same rights for now; the owner has not said how they differ. Both can do everything on a server once approved. There are no groups.
- Once approved, a user receives the server's key in the app to connect. Someone whose access was taken away may have kept it, so replace the key on the server then. Connections that are open at that moment stay open.
- The app hides direct SSH until an approval, but can't prevent it: whoever has an own key can use any other SSH program.
- An approval has no end date. Both bells are only on the dashboard, look for news every 30 seconds, and send nothing outside the app.
- The page of a user doesn't show the last login or past connections, as neither is recorded.
- Users added by an admin don't accept the Terms and Disclaimer themselves.
- The page offers companies groups, which are not built. There is no password reset by the user (only in the web admin panel).
- Connecting to a hand-entered server asks the backend whether the plan is active, so it needs the backend. A changed copy of the app could skip this check; saved servers are safe from that, as the backend holds their keys.
- The Terms and Conditions and the Disclaimer in `auth/view/legal_texts.dart` are drafts: a lawyer must check them, and the company's legal name and address, the law that applies, prices and a privacy policy are missing. The accepted version is stored with each account: change `termsVersion` there, and in the admin panel's `app.js`, whenever a text changes.

**Payment**
- The success message needs the app to be open. After closing it during a payment, the plan is active at the next look at Plan & Billing or My Profile, without a message.
- The button back to the app works on macOS only; elsewhere the user returns by hand. The app must be started once from a build made after 2026-12-31.
- An approved company that has not paid has no end date.
- Plans are not renewed by themselves. The Terms say nothing about payment, prices or refunds yet.

**Terminal limits**
- `xterm` was last released in February 2024. If a Flutter upgrade breaks it, look for a maintained fork.
- When the 1-hour login expires, the next backend call, such as opening Server List or a new tab, returns to login and closes every open terminal and server screen.
- Terminals end when the app is closed. On phones, the system may also end them while another app is in front.
- There is no automatic reconnect. Output keeps the latest 10,000 lines.
- A selection is removed when the text under it changes. Programs that use the mouse themselves, such as `htop`, get the right click instead of the menu.
- Each typed key appears only after the server has sent it back, as in any SSH program. From the owner's Mac to `us-east-1` that takes about 220 ms; only a nearer server makes it shorter.

**File Manager limits**
- It works as the signed-in user, without `sudo`, so system folders can usually be viewed but not changed.
- Rename and move are offered only for what the user created: owned by the signed-in user, outside Linux's own folders, and not a hidden item in the home folder such as `.ssh`. The rule is `canMove` in `files/data/server_files.dart`. Files made with `sudo` belong to root, so they are left out too.
- Archives (.zip, .tar.gz) are extracted into a new folder, never over existing files. Zip needs `unzip` or `python3` on the server. Zips with a password can't be extracted.
- Deleting is permanent; there is no trash. System folders and the user's home folder can't be deleted.
- A folder is downloaded as .zip if the server has `zip`, otherwise as .tar.gz. Phones can download up to 200 MB at a time.
- Folder sizes are not counted for `/`, or when they take longer than 20 seconds.
- Cancelling a folder download stops the command on the server only with OpenSSH 7.9 or later; otherwise it ends with the connection.
- Cron jobs are only those of the signed-in user. Some systems, such as Amazon Linux 2023, have no cron installed.

**Server Activity limits**
- It reads `/proc`, `df` and `ps` over SSH, so only Linux servers work. Very small systems such as Alpine may show no processes, as their `ps` differs.
- Only the last 5 minutes are kept, only while the screen is open. There are no alerts.
- Process CPU is the share of all cores together; `top` shows the share of one core.
- Stop is offered only for the signed-in user's own processes, without `sudo`, and never for `systemd`, `sshd` and similar. The rule is `canStop` in `activity/data/activity_reader.dart`. When signed in as root, it is offered for all others.
- Network traffic of containers and disks that are not local are left out.

**Services & Logs limits**
- It needs systemd, which nearly every Linux server uses, except for example Alpine and most containers.
- Starting and stopping needs root or `sudo` without a password. Without it the user can only look, and may not see every log entry.
- SSH, network, firewall, `systemd` and login services can't be changed, so the user can't lock themselves out. The rule is `_protected` in `services/data/server_services.dart`.
- Whether a service starts with the server is shown but can't be changed.
- A log opens with its last 1,000 lines and keeps 5,000; search and "Errors only" cover only those. A download has the whole period.
- Errors are found by the level of an entry or by words such as "failed", so a harmless line can be marked too.

**Package Installer limits**
- Supported: Ubuntu, Debian, Red Hat, Rocky, Alma, CentOS, Fedora and Amazon Linux 2023. It needs root or `sudo` without a password.
- Docker comes from download.docker.com (on Amazon Linux from Amazon). Everything else comes from the system's own packages, so versions depend on the system. Package names are in `installer/data/install_scripts.dart`; the Docker and Java versions to choose from are in `installer/model/server_package.dart` and need updating from time to time.
- Uninstalling keeps data such as databases, images and websites. It stops if it would remove something the server needs, such as `sudo` or the SSH server. Only software installed with the system's packages can be uninstalled.
- On Red Hat systems, Docker is not installed next to `podman-docker` or `runc`.
- One job per server at a time. Its log is in `/run/aqvion-installer`, readable only by root, until the next job or restart. A job can't be cancelled.
- The user's own script runs as root and is limited to 64 KB.
- Swap that was added stays after uninstalling.
- Jenkins is the long-term support version from pkg.jenkins.io, always on port 8080 and over plain HTTP. It runs on Java 21 or 25: the server's own if it suits, else Java 21 is added for it. The path is set in `/etc/systemd/system/jenkins.service.d/aqvion.conf`. If that Java is uninstalled, Jenkins stops working. Its signing key for Ubuntu and Debian ends in December 2028.
- The first password of Jenkins is never shown or logged, only the command to read it. Git is not installed with Jenkins, but is needed to build from Git.
- Only Docker's data, Java and Node.js can go to a chosen folder. The other programs need the system's own folders. Java then comes from Amazon Corretto and Node.js 24 from nodejs.org, checked against their published checksums; the system does not update them. One such folder per program.
- A folder must be new or empty. On the main disk it is created in `/opt`. Disks that AWS empties when the server stops are not offered.
- `/etc/aqvion-installer` on the server remembers the folders. Docker's folder stays after uninstalling and is used again.
- The Java path is set in `/etc/profile.d/aqvion-java.sh`, for new sign-ins only; services don't read it. It follows the Java that was installed last.
- "Free up space" cleans package downloads, logs above 100 MB, crash reports and Docker's build cache, only what the user ticks. Large folders are shown but never cleaned.

- `htop` is not offered, as Red Hat has it only in an extra package source. Uninstalling Python removes only pip and venv, as the system needs Python itself.

**Docker limits**
- A wrong container port is corrected by itself in Simple Deploy, Update and the test of Build from Git: the server reads the real one from `/proc/<pid>/net/tcp` (`portFunctions` in `docker/data/deploy_script.dart`). Only if the program uses exactly one port; otherwise the output lists them. The server port is never changed.
- Open question (2027-01-02): in the owner's screenshot the lists said "No containers yet" after a deployment, and their program on port 8081 opened in the browser. The cause is not known. Since then the page says so if it can't read an answer; look for that message first.
- Seen on a real server: checking the port, signing in to Quay, and a deployment from the owner's Quay with its figures and address (2027-01-01). The list of running containers was seen there too. Not seen there: controlling, deleting, Update, and asking for another login. Podman's containers are not shown.
- Deploying needs root or `sudo` without a password. Everything else also works for a user in the server's group `docker`.
- One deployment per server at a time. Its script, with the registry login, is in `/run/aqvion-docker`, readable only by root, until it ends.
- The settings of a container are kept in `/etc/aqvion-docker/<name>.env`, readable only by root, and in the container itself, where Docker users can read them. They can't be seen or changed in the app; to change them, remove the container and deploy it again.
- One port and one folder per container. No networks between containers; for that there is Multiple Services. A kept folder is the volume `<name>-data`, which stays when the container is removed.
- Update is offered only for containers started by the app, as it doesn't know the options of others. It stops the container for a moment. Changes to data made by a failed new version, such as in a database, are not undone.
- A program that doesn't answer like a website is only checked for about 40 seconds of running.
- Published ports go past the server's own firewall, as Docker does it. The port must also be open in the cloud, such as in the AWS security group. Addresses are plain HTTP.
- Delete all stopped also deletes stopped containers that other people or programs made, after a question that names them. Containers that failed are deleted one by one. Nothing can be deleted while something is deployed.
- Old images are not removed.
- Saved logins are for admins and sub-admins. Other users can deploy public images, or enter a login for one deployment.
- Whether a login was refused is read from Docker's message, so an unusual registry may only show "could not sign in". A registry often doesn't say whether an image is private or missing.
- The username of the login is kept in the container's label `ai.aqvion.login`, never the token. Another login can be entered only while the app that started the deployment stays open.

**Build from Git limits**
- Seen on the owner's server in a screenshot: fetching public code, building and testing. Push was refused there until the repository existed in Quay with Write for the robot; the owner then said that the test worked. Not seen: a private repository, saving the Dockerfile to Git, and other languages than Java.
- A missing repository or permission at the registry shows only after building. Suggested: check it before building.
- It needs Docker, Git and root or `sudo` without a password on the server. Only addresses with https://. Submodules and Git LFS files are not fetched.
- The server fetches the code twice, for checking and for building. If the branch changed in between, the build stops and the code must be checked again.
- A Git token goes only to the server it was saved for; the rule is in `checkCode` of the view model and in the script's `ask` file. Tokens are given to the server as input, kept in a folder readable only by root, and removed at the end.
- The check for passwords is simple: it finds well-known keys, and passwords in settings files. It shows file and line, never the text. It is a warning and stops nothing.
- Suggested Dockerfiles skip the program's own tests and can need changes. Base images and versions are in `build/data/code_analysis.dart` and need updating from time to time.
- The test only checks that the program answers on its port within about 90 seconds, without settings or a database. Turn it off for others.
- A version that is already in the registry is refused, except `latest`. The page then offers to deploy that version or to enter a new one. The owner's version 1.0 is in Quay (2027-01-02), so pushing works with the real Quay. Quay needs the repository to be there, or a robot account that may create it.
- The commands shown are the main ones, simplified, and told by the script before its first step (`tellCommands` in `core/ssh/server_job.dart`): change them together with the script. If the app corrects the container port, they still show the entered one; the output tells the real one.
- Project files shows names only, not the contents, and at most 3,000 files. Refresh fetches the code again.
- "Deploy it after pushing" is done by the app, so the app must stay open and connected until the push has ended; otherwise the image is only pushed. It starts a new container without settings or a kept folder. If the image already runs there, the app asks before updating it.
- One build per server at a time, in `/run/aqvion-build`. It can't be cancelled and ends after an hour. Docker's build cache stays; "Free up space" cleans it.
- Saving the Dockerfile writes straight to the branch, so it fails for protected branches. For github.com the user can also add it in the browser; Refresh on the page Check then finds it. A public repository can be read with any token, so a wrong one shows only when saving.

**Multiple Services limits**
- Seen on the owner's server in screenshots (2027-01-02): finding both services of the test project, the written Compose file, and a whole run: both built, tested together, pushed to Quay and started with MySQL, both answering with HTTP 200. Not seen there: opening them in the browser, as no server port was entered; updating, stopping, removing, and a failure. The Compose file is written in `build/data/compose_file.dart`, the script in `build/data/stack_scripts.dart`.
- Needs the Docker Compose plugin. The Package Installer adds it with Docker, not on Amazon Linux. If it is missing, the page shows the command.
- All services come from one Git repository and go to one registry with one login. Each needs its own repository there; a missing one shows only when pushing. Trying again skips what was pushed already.
- Finding the folder, database, Redis and the names of settings is simple guessing from common files; everything can be changed on the page Run. Settings for the address of another service are filled in by name, such as `LOGIN_PORT`.
- The test uses an empty database and no ports of the server. Services that need more must be tested otherwise.
- A group is kept in `/etc/aqvion-docker/stacks/<name>`, readable only by root, with the passwords in files next to the Compose file. The database password is not shown in the app, and stays when updating.
- If an update fails, the earlier versions come back; changes made to the database don't.
- One port per service, no kept folders except that of the database, no backup of it. Logs are in Docker, where its containers are also listed one by one; stopping one there stops only that one.
- The Compose file in Git is a copy for people, called `docker-compose.yml` in the main folder. The app doesn't read it. It changes the branch, so after merging it the code must be checked again before building; "Save it to Git" takes care of that by itself.
- One job per server at a time, in `/run/aqvion-stack`. It can't be cancelled.

**Configure Jenkins limits**
- Seen on a real server: plugins, the Git login and the first job fetching the code. Not seen there: the logins of JFrog, Docker registry and Quay used in a job, and Update password. The script is in `installer/data/jenkins_setup_script.dart`.
- The tokens go from the backend through the app to the server, there in the job's script, readable only by root until the next job or restart. Jenkins keeps its own copy, which its admins can use. Removing a connection in the app doesn't remove it from Jenkins.
- Jenkins restarts twice, which stops running builds. Its page and sign-in use plain HTTP.
- Jenkins must be new enough for the current plugins; otherwise the setup stops before changing anything.
- Each login's name in Jenkins comes from its name in the app, such as `quay-client-a`; those called "Git" or "Quay" keep `git-login` and `quay-login`. Renaming a login makes a second entry in Jenkins, and jobs must then use the new name. The first ticked login of a tool has the plain variables, such as `QUAY_NAMESPACE`; the others end in their name. The first job uses the first ticked Git login.
- The first job only fetches the code and lists the files. Building images needs Docker on the server and the right for the user `jenkins` to use it, which the setup doesn't give.
- Jenkins stores passwords so that nobody can read them, so the app can replace one but not show it. A password created by the app is shown once and not stored.
- Update password restarts Jenkins once and changes one server. An own password that is stored in the backend changes first, and stays changed if the server then fails; repeat it in that case. Access tokens made inside Jenkins stay valid.
- Configure Jenkins with a password created by the app: a Jenkins user who is already there keeps the earlier one.
- An installation or other job on the same server must end first.

**Dashboard**
- On mobile, the Terminal card and "More" in the bottom navigation do nothing when tapped.
- The app theme is dark but the dashboard is light, so text on it needs its own dark colour. On mobile, the cards and the bottom navigation are dark.

**Platform and tests**
- Web: the SSH code uses `dart:io` files and raw TCP sockets, which browsers do not support. A web version needs a backend or WebSocket proxy.
- `flutter analyze`: no issues.
- Web: secure storage there is weaker than on devices (browser storage) and needs HTTPS or `localhost`.
- macOS: the project has no Apple signing team, so every rebuild looks like a new app and the keychain asks for its password again. Development builds therefore keep the login in memory only and ask for login at each start. Release builds use the login keychain (`usesDataProtectionKeychain: false`). With a signing team, set it in Xcode and remove the exception in `session_store.dart`.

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

### 2027-01-02 03:43 IST: Noted Kubernetes as next
- **Done:** Showed the owner a drawing of the Kubernetes pages and added the options to the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2027-01-02 03:32 IST: Multiple Services runs on the real server, and shows where
- **Done:** The owner's screenshot shows both services built, tested, pushed and running with MySQL on their server. As they asked, Back and Build are now at the bottom of the page Run, and after deploying the page shows where each service is, with Open, also in the list of groups. In their run no address appeared because no server port was entered, so the app now asks about that first and offers to add ports afterwards.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `data/server_stack.dart`, `model/stack.dart`, `view/stack_groups.dart`, `view/stack_tab.dart`, `view_model/stack_view_model.dart`; `test/features/build/stack_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 239 of 239 tests pass; pictures of both pages. **Not verified:** the new version on the real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 03:19 IST: Buttons no longer fail without a word in Multiple Services
- **Done:** The owner pressed "Copy and add at GitHub" and nothing seemed to happen. The likely reason, not confirmed: a wrong field, or a browser that did not open, was reported far above the button. The page now jumps to the first wrong field, and shows other problems next to the button, with GitHub's address to open by hand.
- **Files created / deleted:** none
- **Files changed:** `lib/features/build/view/stack_tab.dart`, `test/features/build/stack_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 238 of 238 tests pass. **Not verified:** the owner's case itself; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 03:10 IST: Compose file to GitHub
- **Done:** As the owner asked, the page Run of Multiple Services has the same two buttons as the Dockerfile: "Copy and add at GitHub" and "Save it to Git". A file that is there can be changed, after a question. The copy says which files it needs next to it and holds no passwords.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `data/build_scripts.dart`, `data/server_build.dart`, `data/compose_file.dart`, `data/stack_scripts.dart`, `data/server_stack.dart`, `model/build.dart`, `model/stack.dart`, `view/build_tab.dart`, `view/stack_tab.dart`, `view_model/stack_view_model.dart`; `test/features/build/build_screen_test.dart`, `test/features/build/stack_test.dart`, `test/support/fake_stack.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 238 of 238 tests pass; pictures at computer and phone sizes; the new Git commands by themselves on this Mac. **Not verified:** the whole script for saving, a real token and GitHub's page; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 02:59 IST: Multiple Services
- **Done:** As the owner asked, a new item in the Docker menu for projects with several services; see Feature status. The app asks for their number, names and repositories and writes the Compose file itself. Build from Git and the new pages share the code for logins.
- **Files created:** in `lib/features/build/`: `model/stack.dart`, `data/stack_analysis.dart`, `data/compose_file.dart`, `data/stack_scripts.dart`, `data/server_stack.dart`, `view_model/build_logins.dart`, `view_model/stack_view_model.dart` with its generated file, `view/git_login_fields.dart`, `view/stack_groups.dart`, `view/stack_screen.dart`, `view/stack_tab.dart`; `test/features/build/stack_test.dart`, `test/support/fake_stack.dart`
- **Files changed:** in `lib/features/build/`: `data/build_scripts.dart`, `data/server_build.dart`, `view/build_tab.dart`, `view_model/build_view_model.dart`; `lib/features/dashboard/view/dashboard_sidebar.dart`; in `lib/features/workspace/`: `view/workspace_bar.dart`, `view/workspace_host.dart`, `view_model/workspace_view_model.dart`; `test/features/dashboard/dashboard_menu_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`; in `/Users/roshansinha/Desktop/test-project/`: `README.md` and comments in the two `application.properties`
- **Files deleted:** there `.env.example`; the owner had removed `docker-compose.yml`
- **Verified:** `flutter analyze` has no issues; 236 of 236 tests pass; pictures at computer and phone sizes; the scripts on this Mac with a stand-in for Docker: finding the services in the test project, building, testing, pushing, deploying, updating, a failed build, test, push and login, going back to the earlier version, and stopping and removing. **Not verified:** real Docker, Quay and a real server; the script when no service answers in the test, and after its last small change, which tells the app what was pushed; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 02:40 IST: Test project with two services
- **Done:** As the owner asked, split the test project into a login and a registration service with a shared MySQL, in its branch `userservice`; see Roadmap, Build from Git. Not committed or pushed. No app code changed.
- **Files created:** in `/Users/roshansinha/Desktop/test-project/`: `docker-compose.yml`, `.env.example`, and the folders `login-service/` and `registration-service/` with `Dockerfile`, `.dockerignore`, `pom.xml` and `src/`
- **Files changed:** there `pom.xml`, `README.md`; here `CLAUDE.md`
- **Files deleted:** there the old `src/`, whose files moved into the two folders
- **Verified:** both build alone and their tests pass; with a temporary MySQL 8.0 on this Mac: registering, a second time with the same address, wrong and right login, Hello World, and that users stay after a restart. **Not verified:** the Dockerfiles, the Compose file and MySQL 8.4 with real Docker; the pages in a browser.

### 2027-01-02 02:04 IST: Asks about deploying only once
- **Done:** The owner asked why the app offers to deploy what is already deployed, and asks twice. Build from Git now reads the containers after the test, after the push and when the user returns to it. If an earlier version is there, it asks once whether to update it, and the Docker screen doesn't ask again. Once the version is deployed, it says so with a button to Docker.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `data/server_build.dart`, `model/build.dart`, `view/build_tab.dart`, `view_model/build_view_model.dart` and its generated file; in `lib/features/docker/`: `view/docker_tab.dart`, `view_model/deploy_draft.dart`; `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 227 of 227 tests pass. The owner's screenshot shows the version before this one on their real server: built, tested with its output, and pushed to Quay as version 4.0, then the question. **Not verified:** this version on a real server and in the running macOS app; Android, iOS and Windows.

### 2027-01-02 01:50 IST: Test result, and a second question about deploying
- **Done:** As the owner asked with a screenshot of the page Image: "Test passed" or "Test failed" with the output of the test; the question about deploying after the test, if it was not ticked before (the push goes on meanwhile); and the commands already on the page Image, which follow what is typed. An answer with HTTP 500 or higher is marked as an error, but still pushed.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `data/build_scripts.dart`, `model/build.dart`, `view/build_tab.dart`, `view_model/build_view_model.dart` and its generated file; `lib/core/ssh/server_job.dart`, `lib/features/installer/view/command_view.dart`, `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 226 of 226 tests pass; the script is valid for a real shell; pictures at computer and phone sizes. The owner's screenshot shows the version before this one in the macOS app. **Not verified:** real Docker and a real server; the running macOS app with this version; Android, iOS and Windows.

### 2027-01-02 01:41 IST: Commands shown while building and deploying
- **Done:** As the owner asked, Build from Git shows the commands of each step next to the live steps, with what each one does in simple words, for reading only. Simple Deploy and Update show them too. The step that runs is highlighted. Passwords and tokens are never part of it.
- **Files created:** `lib/features/installer/view/command_view.dart`
- **Files changed:** `lib/core/ssh/server_job.dart`; in `lib/features/build/`: `data/build_scripts.dart`, `view/build_tab.dart`, `view_model/build_view_model.dart` and its generated file; in `lib/features/docker/`: `data/deploy_script.dart`, `view/deploy_progress.dart`, `view_model/docker_view_model.dart` and its generated file; `lib/features/installer/view_model/installer_view_model.dart`, `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 224 of 224 tests pass; the scripts are valid for a real shell on this Mac, and the shown commands contain no secret, also with quotes and spaces in names; pictures at computer and phone sizes. **Not verified:** a real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 01:36 IST: Folders of the project in Build from Git
- **Done:** As the owner asked with a picture, the page Check shows the project as a tree, with the chosen folder next to it (on phones only the tree), and has a Refresh button. A missing Dockerfile is marked. Fixed on the way: checking a project with more than about 3,000 files failed.
- **Files created:** `lib/features/build/model/project_folder.dart`, `lib/features/build/view/project_files.dart`
- **Files changed:** in `lib/features/build/`: `data/build_scripts.dart`, `data/server_build.dart`, `model/build.dart`, `view/build_tab.dart`, `view_model/build_view_model.dart`; `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 223 of 223 tests pass; pictures at computer and phone sizes with the file names of the test project, before the last small changes; the listing of 9,000 files with real Git on this Mac. **Not verified:** a real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 01:28 IST: Deploy after pushing, or skip it
- **Done:** As the owner asked, Build from Git can also deploy the image once it is pushed; see Feature status and Build from Git limits. If building or pushing fails, nothing is deployed.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `view/build_tab.dart`, `view_model/build_view_model.dart`; in `lib/features/docker/`: `view/docker_tab.dart`, `view_model/deploy_draft.dart`; `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 222 of 222 tests pass. **Not verified:** a real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 01:16 IST: Dockerfile by pull request
- **Done:** As the owner decided, "Copy and add at GitHub" comes before "Save it to Git", and its steps lead to a new branch and a pull request.
- **Files created / deleted:** none
- **Files changed:** `lib/features/build/view/build_tab.dart`, `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; the tests of build, docker, workspace and dashboard pass. The others were not run again, as only this page changed. **Not verified:** GitHub's page; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 01:15 IST: Saving the Dockerfile to GitHub
- **Done:** Two things for the owner's error "git". The message now tells a token without the right to write from one that is wrong or expired, and quotes GitHub. New button "Copy and add at GitHub": copies the Dockerfile and opens GitHub's page for a new file in the browser, which needs no token.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `data/build_scripts.dart`, `model/build.dart`, `view/build_tab.dart`; `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 218 of 218 tests pass; the messages on this Mac with four sample answers in GitHub's format. **Not verified:** the owner's token; GitHub's page with the new button; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 01:07 IST: Noted service names with Nginx
- **Done:** Added the owner's wish to open services by server address and name to the Roadmap, under Domain & HTTPS. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2027-01-02 00:57 IST: The app finds the program's real port
- **Done:** The owner had put the server port, 8085, into the Dockerfile, so the test looked at the wrong port and failed, although the program ran on 8080. They asked that this should not happen. Build from Git and Simple Deploy now find the port that the program really uses, say so in the output, and go on with it; Deploy it now gets the right one too. Short texts explain the two ports.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/docker/`: `data/deploy_script.dart`, `view/deploy_form.dart`; in `lib/features/build/`: `data/build_scripts.dart`, `view_model/build_view_model.dart`, `view/build_tab.dart`; `test/features/docker/docker_test.dart`, `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 216 of 216 tests pass; both scripts on this Mac with a stand-in for Docker in eight situations: wrong, right, two and no ports, a database, and an update. **Not verified:** real Docker and the owner's server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 00:51 IST: Noted the error "git"
- **Done:** As the owner asked, noted for later that the Dockerfile can't be saved to GitHub; see Roadmap. Their screenshot shows the new message of the entry below in the running app. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2027-01-02 00:39 IST: What to do when a version exists or a Git token can't write
- **Done:** The owner's screenshots showed two dead ends in Build from Git. If the version is already in the registry, the page now has the buttons "Deploy 1.0" and "Enter a new version" instead of "Try again", which could not help. If the Git token may not write, the message says that the build can go on, and which right the token needs to save the Dockerfile.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/build/`: `data/build_scripts.dart`, `view/build_tab.dart`, `view_model/build_view_model.dart` and its generated file; `test/features/build/build_screen_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 216 of 216 tests pass. **Not verified:** the new buttons on the owner's server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 00:31 IST: The container list no longer stops without a word
- **Done:** While looking for the reason of an empty list in the owner's screenshot, found that an answer of Docker that the app could not read ended the updates silently and left the old list. The page now shows a message and tries again every 8 seconds, also if Docker has containers but doesn't describe them. Whether this was the owner's case is not known.
- **Files created / deleted:** none
- **Files changed:** `lib/features/docker/data/server_docker.dart`, `test/features/docker/docker_test.dart`, `test/support/fake_docker.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 215 of 215 tests pass. **Not verified:** the owner's server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-02 00:25 IST: Build from Git confirmed, and a design for learning
- **Done:** The owner said that the test worked, so Build from Git is now Done. Showed them a drawing of a page that also explains the commands; see Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** by the owner and their screenshot. **Not verified:** the finished push and the deployment, of which there is no screenshot.

### 2027-01-01 22:28 IST: Build from Git works
- **Done:** As the owner asked ("create Login", understood as logic), the preview is now the real feature; see Feature status and Build from Git limits. It is a server screen like the others, so the server is chosen first and it stays open in the bar at the bottom. The owner has pushed the test project to `https://github.com/IProgrammercube/test-project` (public, branch `master`).
- **Files created:** in `lib/features/build/`: `model/build.dart`, `data/code_analysis.dart`, `data/build_scripts.dart`, `data/server_build.dart`, `view_model/build_view_model.dart` with its generated file, `view/build_tab.dart`; `lib/features/docker/view_model/deploy_draft.dart`, `test/features/build/code_analysis_test.dart`, `test/support/fake_build.dart`
- **Files changed:** `lib/features/build/view/build_screen.dart`; in `lib/features/docker/view/`: `deploy_form.dart`, `docker_tab.dart`, `registry_login.dart`; `lib/features/dashboard/view/dashboard_sidebar.dart`; in `lib/features/workspace/`: `view/workspace_bar.dart`, `view/workspace_host.dart`, `view_model/workspace_view_model.dart`; `test/features/build/build_screen_test.dart`, `test/features/dashboard/dashboard_menu_test.dart`, `test/features/docker/docker_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** `lib/features/build/view/build_sample.dart`
- **Verified:** `flutter analyze` has no issues; 214 of 214 tests pass; the real scripts on this Mac: checking the owner's public test project, saving a Dockerfile to a local repository, and building with a stand-in for Docker in nine situations; that Git gets the token only for its own server; that the base images for Java, Node.js, Python, Go and nginx exist; pictures at computer and phone sizes. **Not verified:** real Docker, a real server and a real push; a private repository with a real token; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-01 22:12 IST: Test project for Build from Git
- **Done:** As the owner asked, a small Java Spring Boot project outside this one; see Roadmap, Build from Git. No app code changed.
- **Files created:** in `/Users/roshansinha/Desktop/test-project/`: `pom.xml`, `mvnw`, `mvnw.cmd`, `.mvn/wrapper/maven-wrapper.properties`, `.gitignore`, `README.md`, and the program, pages and tests in `src/`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** it builds and its tests pass; registering, logging in and the Hello World page tried while it ran on this Mac. **Not verified:** building it with Docker.

### 2027-01-01 22:02 IST: Build from Git is easier to find
- **Done:** The owner could not find it. The menu now shows the tag "Preview" instead of "Soon", and the Docker page has a button that opens it with the current server chosen. In a short window, the items under Docker opened below the edge, so the menu now scrolls to them.
- **Files created / deleted:** none
- **Files changed:** `lib/features/dashboard/view/dashboard_sidebar.dart`, `lib/features/build/view/build_screen.dart`, `lib/features/docker/view/docker_tab.dart`, `test/features/docker/docker_test.dart`, `test/features/dashboard/dashboard_menu_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 205 of 205 tests pass; a picture of the Docker page. **Not verified:** the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-01 21:58 IST: Pages of Build from Git, as a preview
- **Done:** The owner chose Build from Git as the next feature and asked for the UI first; see Feature status. It opens from the Docker menu, which keeps the tag "Soon" until it works.
- **Files created:** in `lib/features/build/view/`: `build_screen.dart`, `build_sample.dart`; `test/features/build/build_screen_test.dart`
- **Files changed:** `lib/features/dashboard/view/dashboard_sidebar.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 203 of 203 tests pass; pictures of all pages at computer and phone sizes. **Not verified:** the sample Dockerfile with real Docker; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-01 21:54 IST: Demo notes as PDF
- **Done:** As the owner asked, the demo notes as a 2-page PDF with the same content. No app code changed.
- **Files created:** `docs/Demo-Notes.pdf`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** every page viewed.

### 2027-01-01 21:45 IST: Demo notes
- **Done:** As the owner asked, wrote down how the app handles a refused registry login and stopped containers, as steps with what to say. The owner called it nice and wrote "We test it"; whether that means tested on the real server is not clear, so the feature is not marked Done. No app code changed.
- **Files created:** `docs/Demo-Notes.md`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** the steps against the app's code and tests. **Not verified:** the whole demo on a real server.

### 2027-01-01 21:33 IST: Saved logins offered at once, and a list of stopped containers
- **Done:** The owner's screenshot showed that the saved Quay login was hidden until an image was entered. The app now says that logins are saved and lists them by username; selecting one fills in the start of the image. A refused image without a login offers the saved one, and if that is refused too, its token is asked for. Update has the same field. As the owner asked, stopped containers have a list of their own with Delete and Delete all stopped. Fixed a fault of the entry below: changing the registry after typing a token caused an error.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/docker/`: `model/container.dart`, `view/container_list.dart`, `view/deploy_form.dart`, `view/docker_tab.dart`, `view/registry_login.dart`; `test/features/docker/docker_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 199 of 199 tests pass; pictures at computer and phone sizes. The owner's screenshot shows the version before this one on the real server. **Not verified:** deleting, and a refused login, on a real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-01 21:22 IST: Several logins per tool, and a new login when one is refused
- **Done:** As the owner asked: several named logins for Git, JFrog, Docker registry and Quay; choosing one in Simple Deploy; entering the details in Docker when a login is refused or missing, also for Update; ticking which logins Jenkins gets. Logins saved earlier keep their names in Jenkins.
- **Files created:** in `lib/features/docker/`: `model/login_choice.dart`, `view/registry_login.dart`
- **Files changed:** in `lib/features/connections/`: `data/connections_api.dart`, `data/connections_repository.dart`, `model/connection.dart`, `view_model/connections_view_model.dart`, `view/connection_form.dart`, `view/connections_screen.dart`, `view/configure_jenkins.dart`; in `lib/features/docker/`: `data/deploy_script.dart`, `data/server_docker.dart`, `model/container.dart`, `view/deploy_form.dart`, `view/deploy_progress.dart`, `view/docker_tab.dart`, `view_model/docker_view_model.dart`; in `lib/features/installer/`: `data/jenkins_setup_script.dart`, `model/jenkins_setup.dart`; their generated files; `test/features/connections/connections_test.dart`, `test/features/docker/docker_test.dart`, `test/features/installer/installer_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 195 of 195 tests pass; the deployment script on this Mac with stand-in commands: accepted and refused logins, no network, a private and a missing image, and that a refused update leaves the container alone; pictures at computer and phone sizes. **Not verified:** a refused login and several logins with real Docker, Quay and Jenkins; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2027-01-01 02:34 IST: Noted that Docker and Kubernetes stay separate
- **Done:** Added the owner's decision, and what was discussed about the place of Docker Compose in the menu, to the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2027-01-01 02:26 IST: PDF guide about Docker and Docker Compose
- **Done:** As the owner asked, a 5-page study guide in simple words: containers, networks, volumes, Docker commands and Compose, with Shop and Billing as the example. No app code changed.
- **Files created:** `docs/Docker-and-Compose-Guide.pdf`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** the YAML examples can be read and their names match; every page viewed. **Not verified:** the commands and the Compose file with real Docker, which is not on this Mac.

### 2027-01-01 02:20 IST: Noted the design of Docker Compose
- **Done:** Showed the owner a drawing of the Docker Compose page and added its parts to the Roadmap, as they asked. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2027-01-01 02:16 IST: Noted Docker Compose
- **Done:** Added the owner's idea of deploying several containers together from a YAML file to the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2027-01-01 02:13 IST: Noted the points discussed so far
- **Done:** As the owner asked, added the flow of Build from Git and the points still to discuss or check to the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2026-12-31 22:57 IST: Noted the Playbook
- **Done:** Added the owner's idea of installing Docker, Java, Jenkins and Git with one button to the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2026-12-31 05:18 IST: Noted Domain & HTTPS
- **Done:** Added the idea of names and HTTPS for containers to the Roadmap, as the owner asked. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2026-12-31 05:13 IST: Container lists in the owner's design, and opening the port later
- **Done:** The lists follow the picture the owner sent: two boxes with rows, coloured labels, "See why" and the last message of a container that doesn't work. The owner's first deployment worked, but the port was closed for other computers, so the browser could not open it: Update can now change this, and the message explains it. In the owner's screenshot the lists were still empty after the deployment, for a reason not known, so reading is more robust and says why if Docker refuses.
- **Files created:** `lib/features/docker/view/container_list.dart`
- **Files changed:** in `lib/features/docker/`: `model/container.dart`, `data/deploy_script.dart`, `data/server_docker.dart`, `view/deploy_form.dart`, `view/docker_tab.dart`; `test/features/docker/docker_test.dart`, `test/support/fake_docker.dart`, `CLAUDE.md`
- **Files deleted:** `lib/features/docker/view/container_card.dart` (replaced)
- **Verified:** `flutter analyze` has no issues; 188 of 188 tests pass. **Not verified:** the lists and Update on the real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 05:07 IST: Image addresses copied from the browser
- **Done:** The owner's first deployment failed, as the image had the address of Quay's web page, with `/repository/` in it. The app now corrects such addresses of Quay and Docker Hub. The name and ports stay in the form after pressing Deploy, for another try.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/docker/`: `model/container.dart`, `view/deploy_form.dart`; `test/features/docker/docker_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 187 of 187 tests pass. The owner's screenshot shows the page working with Docker 29 on the real server, up to the download. **Not verified:** a finished deployment on a real server; the running macOS app, which was not restarted.

### 2026-12-31 04:58 IST: More tools to install, and Docker with Simple Deploy
- **Done:** As the owner asked, first twelve tools in the Package Installer, then the Docker section after the agreed design; see Feature status. The running of jobs on the server moved from the installer to `core`, as Docker uses it too.
- **Files created:** `lib/core/ssh/server_job.dart`; in `lib/features/docker/`: `model/container.dart`, `data/deploy_script.dart`, `data/server_docker.dart`, `view_model/docker_view_model.dart` and `view_model/container_log_view_model.dart` with their generated files, and in `view/`: `docker_screen.dart`, `docker_tab.dart`, `container_card.dart`, `container_log_screen.dart`, `deploy_form.dart`, `deploy_progress.dart`; `test/features/docker/docker_test.dart`, `test/support/fake_docker.dart`
- **Files changed:** in `lib/features/installer/`: `model/server_package.dart`, `data/install_scripts.dart`, `data/jenkins_setup_script.dart`, `data/package_installer.dart`, `view/installer_tab.dart`, `view/installer_widgets.dart`, `view/job_progress.dart`, `view_model/installer_view_model.dart`; in `lib/features/connections/`: `data/connections_repository.dart`, `view_model/connections_view_model.dart`; in `lib/features/dashboard/view/`: `dashboard_mobile.dart`, `dashboard_sidebar.dart`; in `lib/features/workspace/`: `view/workspace_bar.dart`, `view/workspace_host.dart`, `view_model/workspace_view_model.dart`; `test/features/dashboard/dashboard_menu_test.dart`, `test/features/installer/installer_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 187 of 187 tests pass; names of the tools in the public Rocky 9 and Ubuntu 24.04 package lists; on this Mac with stand-in commands: installing and uninstalling each tool, reading containers, and deploying and updating in ten situations, including a busy port, a crash and the return to the earlier version; pictures at computer and phone sizes. **Not verified:** real Docker and a real server; the names of the tools on Debian, Fedora and Amazon Linux; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 04:10 IST: Configure Jenkins works on a real server
- **Done:** The owner's screenshot shows the first job on their server: it uses the saved Git login and fetches the code. The owner is happy that logins are ready in Jenkins. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** by the owner's screenshot. **Not verified:** the end of that build, which is not in the picture; the other logins in a job; Update password on a real server.

### 2026-12-31 04:07 IST: Update password for the Jenkins user
- **Done:** The owner asked for it. New button on the Configure Jenkins page: a strong password is filled in, or the user types an own one of at least 8 characters. Plugins, jobs, logins and port are not touched.
- **Files created / deleted:** none
- **Files changed:** `lib/features/connections/view/configure_jenkins.dart`; in `lib/features/installer/`: `data/jenkins_setup_script.dart`, `model/server_package.dart`, `view/job_progress.dart`, `view_model/installer_view_model.dart`; `test/features/connections/connections_test.dart`, `test/features/installer/installer_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 176 of 176 tests pass; on a real Jenkins 2.516.2 on this Mac, in a temporary folder: the old password is refused, the new one works, a signed-in browser is signed out, and an unknown user or a Jenkins that is not set up is refused. **Not verified:** a real server and the current Jenkins; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 03:48 IST: Configure Jenkins works
- **Done:** As the owner asked, the button now sets up Jenkins on the chosen server; see Feature status. The app checks first that Jenkins is installed and that the user has root rights, asks, then shows live steps like the Package Installer.
- **Files created:** in `lib/features/installer/`: `data/jenkins_setup_script.dart`, `model/jenkins_setup.dart`
- **Files changed:** in `lib/features/connections/`: `data/connections_api.dart` and its generated file, `data/connections_repository.dart`, `view_model/connections_view_model.dart`, `view/configure_jenkins.dart`, `view/connections_screen.dart`; in `lib/features/installer/`: `data/install_scripts.dart`, `model/server_package.dart`, `view/job_progress.dart`, `view_model/installer_view_model.dart`; `test/features/connections/connections_test.dart`, `test/features/installer/installer_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 174 of 174 tests pass; on a real Jenkins 2.516.2 on this Mac, in a temporary folder: new user and login, no access without login, address, variables, repeating, new password, other port, and that no secrets stay in files of the setup. The plugin calls were compared with the plugins' source code. **Not verified:** the plugins, the logins in Jenkins and the first job, which had stand-ins, as the plugins need a newer Jenkins and the owner did not want a download on this Mac; a real server; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 03:26 IST: Jenkins in the Package Installer
- **Done:** As the owner asked, Jenkins can be installed and uninstalled. The app checks port 8080 and Java, installs, starts it, waits until it answers, and shows its address and how to read the first password. Uninstalling keeps `/var/lib/jenkins`.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/installer/`: `model/server_package.dart`, `data/install_scripts.dart`, `view/installer_widgets.dart`, `view/installer_tab.dart`, `view/job_progress.dart`; `test/features/installer/installer_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 173 of 173 tests pass; the scripts run on this Mac with stand-in Linux commands: Red Hat, Amazon Linux and Ubuntu, with a suitable, an unsuitable and no Java, a busy port, a second run and uninstalling. The package addresses, key and service settings were checked at the Jenkins project. **Not verified:** a real installation of Jenkins; the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 03:05 IST: Study notes about connections
- **Done:** As the owner asked, notes in simple words about Git, Jenkins, registries, JFrog, tokens and robot accounts: what each is used for and how to set it up. No app code changed.
- **Files created:** `docs/Study-Notes-Connections.md`
- **Files changed:** `CLAUDE.md`
- **Files deleted:** none
- **Verified:** the Quay steps against the owner's screenshots. **Not verified:** the menu names at GitHub, Docker Hub and JFrog, which may differ slightly.

### 2026-12-31 02:53 IST: Test connection for Quay, Docker registry and JFrog
- **Done:** As the owner asked, Test connection now works in all four forms. The Quay field "Organisation" is now "Organisation or username", as the owner's Quay account is a personal one.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/connections/`: `model/connection.dart`, `view/connection_form.dart`, `view/connections_screen.dart`; `test/features/connections/connections_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 172 of 172 tests pass. The owner's screenshots show the earlier version in the macOS app, with a saved Git login. **Not verified:** the new version in the running app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 01:35 IST: Connections are saved, and Git is tested
- **Done:** As the owner asked, Save and Test connection now work through the backend. The result is shown in the form. A saved entry can be changed, also without entering the token again, and removed. A Git address must start with https://, as tokens don't work with SSH. Configure Jenkins is still a preview.
- **Files created:** in `lib/features/connections/data/`: `connections_api.dart` with its generated file, `connections_repository.dart`; generated files of `lib/features/connections/model/connection.dart`
- **Files changed:** in `lib/features/connections/`: `model/connection.dart`, `view_model/connections_view_model.dart`, `view/connections_screen.dart`, `view/connection_form.dart`, `view/configure_jenkins.dart`; `lib/features/dashboard/view/dashboard_sidebar.dart`, `test/features/connections/connections_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 171 of 171 tests pass. The owner's screenshot shows the earlier design in the running macOS app. **Not verified:** the new version in the running app, which was not restarted; a real token; Android, iOS and Windows.

### 2026-12-31 01:08 IST: Design of Jenkins & Connections
- **Done:** As the owner asked for the design first: a menu item with five forms and Configure Jenkins; see Feature status. The fields are checked, for example that no login is part of an address. A note on the page says that it is a preview.
- **Files created:** in `lib/features/connections/`: `model/connection.dart`, `view_model/connections_view_model.dart`, `view/connections_screen.dart`, `view/connection_form.dart`, `view/configure_jenkins.dart`; `test/features/connections/connections_test.dart`
- **Files changed:** `lib/features/dashboard/view/dashboard_sidebar.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 169 of 169 tests pass; pictures at computer and phone sizes. **Not verified:** the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 00:46 IST: New design of My Profile
- **Done:** As the owner asked for a professional page: coloured banner with initials and tags, three figures (plan, time left, servers in use), and two columns with account details, what the user can do, subscription and payment history. On phones, everything is in one column.
- **Files created:** `lib/features/profile/view/profile_widgets.dart`
- **Files changed:** `lib/features/profile/view/profile_screen.dart`, `test/features/profile/profile_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 163 of 163 tests pass; pictures at computer and phone sizes. **Not verified:** the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 00:36 IST: Message after paying, and My Profile
- **Done:** As the owner asked: a "Payment successful" message in the app after paying, also when the user has opened another screen meanwhile, and a profile page with subscription and payment history. The owner's first test payment on Razorpay's page arrived; its entry in the history was deleted at the owner's request (see the backend's log).
- **Files created:** in `lib/features/billing/view/`: `billing_widgets.dart` (parts moved from `billing_screen.dart`), `payment_success_dialog.dart`; `lib/features/profile/view/profile_screen.dart`, `test/features/profile/profile_test.dart`
- **Files changed:** `lib/main.dart`; in `lib/features/`: `auth/model/registration.dart` and its generated files, `auth/view/registration_screen.dart`, `billing/view/billing_screen.dart`, `billing/view_model/payment_view_model.dart` and its generated file, `dashboard/view/dashboard_header.dart`, `dashboard/view/dashboard_sidebar.dart`; `test/features/auth/registration_test.dart`, `test/features/billing/billing_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 162 of 162 tests pass; pictures of the message and the profile. **Not verified:** the running macOS app, which was not restarted; Android, iOS and Windows.

### 2026-12-31 00:23 IST: Razorpay test keys in use
- **Done:** The owner entered the test keys in the backend, so Plan & Billing can now offer the Pay button. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** see the backend's log. **Not verified:** the Pay button in the running app and a completed payment.

### 2026-12-31 00:11 IST: Payment with Razorpay (test mode)
- **Done:** The owner asked for the integration. New Plan & Billing page, payment in the browser, payment after the registration of a company, reminder and page when a plan ends; see Feature status. The tag with the days left opens Plan & Billing. Added the `url_launcher` package and the link `aqvionai://` on macOS, so the app must be stopped and started again, not only reloaded.
- **Files created:** `lib/core/network/browser.dart`; in `lib/features/billing/`: `model/billing.dart`, `data/billing_api.dart` and `view_model/payment_view_model.dart` with their generated files, `data/billing_repository.dart`, `view_model/billing_provider.dart`, `view/billing_screen.dart`, `view/payment_panel.dart`, `view/plan_notice.dart`; `test/features/billing/billing_test.dart`
- **Files changed:** in `lib/features/auth/`: `model/registration.dart` and its generated files, `view/company_steps.dart`, `view/registration_screen.dart`, `view_model/plan_check.dart`; in `lib/features/dashboard/view/`: `dashboard_header.dart`, `dashboard_mobile.dart`, `dashboard_screen.dart`, `dashboard_sidebar.dart`, `dashboard_web.dart`; `macos/Runner/Info.plist`, `pubspec.yaml`, `pubspec.lock`, generated plugin files for macOS, Windows and Linux, `test/features/auth/registration_test.dart`, `test/features/dashboard/dashboard_menu_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 156 of 156 tests pass; pictures of the screens; a macOS build in a separate copy, which contains the link. **Not verified:** Razorpay itself, as the keys are missing; opening the browser and the way back in the running macOS app; Android, iOS and Windows.

### 2026-12-30 23:56 IST: Payment postponed
- **Done:** Noted the owner's wishes and the suggestions for payment in the Roadmap. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`

### 2026-12-30 23:53 IST: Test prices of the plans
- **Done:** As the owner asked, the plan page of the company registration shows Alpha ₹2, Beta ₹3 and Gamma ₹5 a month. Still only shown; nothing is charged.
- **Files created / deleted:** none
- **Files changed:** `lib/features/auth/view/company_steps.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` and the tests in `test/features/auth`. **Not verified:** the other tests were not run again, as only the shown prices changed; the running macOS app.

### 2026-12-30 06:09 IST: Bell for users, and a page for each user
- **Done:** As the owner asked, a company user gets a bell when a request is approved or disapproved, or access is taken away; see Feature status. Users & Roles has a more professional look, and a click on a user shows all that is known, including which servers they can connect to. The approve buttons are now shared by both screens.
- **Files created:** in `lib/features/access/view/`: `my_requests_screen.dart`, `access_widgets.dart`, `access_decision_buttons.dart`; in `lib/features/team/view/`: `member_screen.dart`, `member_widgets.dart`
- **Files changed:** in `lib/features/access/`: `data/access_api.dart` and `model/access_request.dart` with their generated files, `data/access_repository.dart`, `view/access_bell.dart`, `view/access_requests_screen.dart`, `view_model/access_requests_view_model.dart`; `lib/features/dashboard/view/dashboard_header.dart`; in `lib/features/team/`: `model/team_member.dart` and its generated files, `view/team_screen.dart`; `test/features/access/access_test.dart`, `test/features/team/team_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 147 of 147 tests pass; pictures of the new screens at computer and phone sizes. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 05:58 IST: Server of the old AWS key no longer exists
- **Done:** The owner said so, so the notes no longer call the key urgent. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** on GitHub, without login: the key's file still opens in four branches and in the old commit, but not in the latest `claudwork`. **Not verified:** that the server is gone and that no other server accepts the key.

### 2026-12-30 05:44 IST: Old AWS key removed from the project
- **Done:** At the owner's request, deleted the private key file, which no code used, and made git skip `.pem` files. Not committed or pushed, so GitHub still has the key, and the server may still accept it.
- **Files created:** none
- **Files changed:** `.gitignore`, `CLAUDE.md`
- **Files deleted:** `assets/aws-server.pem`
- **Verified:** `flutter analyze` has no issues; 141 of 141 tests pass. **Not verified:** a new build of the app; older builds in `build/` still contain the key.

### 2026-12-30 05:41 IST: Checked where the old AWS key is
- **Done:** Found that the GitHub repository is public, and that the key is in all five of its branches. No code in the app uses the file; it is bundled because `pubspec.yaml` includes the whole `assets/` folder. The key was not opened, and nothing was removed yet.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** the repository's page answers without login. **Not verified:** whether the key still opens the AWS server.

### 2026-12-30 05:30 IST: Direct SSH for sub-admins checked
- **Done:** The owner confirmed that a company's admin and sub-admins have the direct SSH terminal. It was already built so; the test now covers sub-admins too. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `test/features/access/access_test.dart`, `CLAUDE.md`
- **Verified:** 9 of 9 access tests pass. **Not verified:** the other tests were not run again, as no app code changed; the running macOS app.

### 2026-12-30 05:28 IST: Access to servers only after approval
- **Done:** As the owner asked, users of a company see the servers but connect only after an admin or sub-admin approves their request; see Feature status. All tools that ask for a server show locked ones as such. The terminal asks such users for a server first and offers "Another server" only once one is approved. `admin` keeps all options. Looking for new requests stops when the login has run out, so it never closes open terminals.
- **Files created:** in `lib/features/access/`: `model/access_request.dart` and `data/access_api.dart` with their generated files, `data/access_repository.dart`, `view_model/access_requests_view_model.dart`, and in `view/`: `access_bell.dart`, `access_requests_screen.dart`, `request_access_dialog.dart`; `lib/features/servers/view_model/manual_connection_check.dart`, `test/features/access/access_test.dart`
- **Files changed:** `lib/core/storage/session_store.dart`; in `lib/features/`: `auth/view_model/plan_check.dart`, `dashboard/view/dashboard_header.dart`, `servers/model/saved_server.dart` and its generated files, `servers/view/server_card.dart`, `servers/view/server_list_screen.dart`, `servers/view/server_picker_dialog.dart`, `terminal/view_model/terminal_view_model.dart`, `workspace/view/open_window.dart`; `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 140 of 140 tests pass, including that an account without a role keeps every option; pictures of the screens. **Not verified:** the running macOS app, which was not rebuilt; a real server; Android, iOS and Windows.

### 2026-12-30 04:58 IST: Users & Roles for companies
- **Done:** As the owner asked, a company's admin and sub-admins add users with a role, and add servers for the whole organisation. "Users & Roles" in the menu is now a screen; the form shows the organisation the user will belong to. Users with other roles see the servers without Add or Remove. The dashboard header shows the role. "Company name" in the registration is now "Organisation name". Free trials are unchanged.
- **Files created:** in `lib/features/team/`: `model/team_member.dart` and `data/team_api.dart` with their generated files, `data/team_repository.dart`, `view_model/team_view_model.dart`, `view/team_screen.dart`, `view/add_member_dialog.dart`; `test/features/team/team_test.dart`
- **Files changed:** in `lib/features/`: `auth/model/registration.dart` and its generated files, `auth/view/registration_screen.dart`, `dashboard/view/dashboard_header.dart`, `dashboard/view/dashboard_sidebar.dart`, `servers/view/server_card.dart`, `servers/view/server_list_screen.dart`; `test/features/auth/registration_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 132 of 132 tests pass; pictures of the new screen and form at computer and phone sizes, before the form's background became white. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 04:41 IST: Email code and plan steps for companies
- **Done:** As the owner asked, registering a company continues with an email code page, which can be skipped for now, and a page with three sample plans, Alpha, Beta and Gamma. The account is created at the end, with the chosen plan; going back keeps what was entered. The free trial is unchanged. Razorpay comes later.
- **Files created:** `lib/features/auth/view/company_steps.dart`
- **Files changed:** `lib/features/auth/view/registration_screen.dart`, `lib/features/auth/model/registration.dart` and its generated files, `test/features/auth/registration_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 128 of 128 tests pass; pictures of both pages at computer and phone sizes. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 04:37 IST: Dashboard header with name and account type
- **Done:** As the owner asked, the dashboard shows who is signed in and the account type, on wide and mobile layouts, plus the company and the days left of a trial. If the account can't be loaded, it offers a retry. The dashboard's headings, nearly invisible before, are now dark.
- **Files created:** `lib/features/dashboard/view/dashboard_header.dart`, `lib/features/auth/view_model/account_provider.dart`
- **Files changed:** `lib/features/dashboard/view/dashboard_web.dart`, `lib/features/dashboard/view/dashboard_mobile.dart`, `lib/features/auth/model/registration.dart` and its generated files, `test/features/dashboard/dashboard_menu_test.dart`, `test/features/auth/auth_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 125 of 125 tests pass; pictures with sample accounts at computer and phone sizes. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 04:26 IST: Any password in the registration for now
- **Done:** As the owner asked, the registration page only needs some password, entered twice. The backend decides how long it must be: any length on this computer, 12 characters elsewhere.
- **Files created / deleted:** none
- **Files changed:** `lib/features/auth/view/registration_screen.dart`, `test/features/auth/registration_test.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 118 of 118 tests pass. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 04:23 IST: Registration works without email for now
- **Done:** After registering, the app says that the account is ready, or that the company waits for approval, and leads back to login. If the backend requires confirmation, it shows the earlier "Confirm your email" page.
- **Files created / deleted:** none
- **Files changed:** in `lib/features/auth/`: `model/registration.dart`, `data/auth_api.dart`, `view_model/registration_view_model.dart` and their generated files, `data/auth_repository.dart`, `view/registration_screen.dart`; `test/features/auth/registration_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues; 118 of 118 tests pass. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 04:13 IST: Registration connected to the backend
- **Done:** "Start free trial" and "Register as Enterprise" now create accounts, then show what to do next, with a button for a new link. Login accepts username or email. When a trial has ended, the terminal also refuses servers entered by hand. The web admin panel that the owner asked for is in the backend project; see its log.
- **Files created:** in `lib/features/auth/`: `model/registration.dart`, `view_model/registration_view_model.dart` and their generated files, `view_model/plan_check.dart`
- **Files changed:** in `lib/features/auth/`: `data/auth_api.dart` and its generated file, `data/auth_repository.dart`, `view/legal_texts.dart`, `view/registration_screen.dart`, `view/server_login_screen.dart`, `view_model/login_view_model.dart`; `lib/features/terminal/view_model/terminal_view_model.dart`; `test/features/auth/registration_test.dart`, `test/features/terminal/terminal_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 116 of 116 tests pass; the app's own network code registered, asked for a new link and logged in on the real backend, with throwaway accounts. **Not verified:** the running macOS app, which was not rebuilt; Android, iOS and Windows.

### 2026-12-30 03:40 IST: Terms and Disclaimer in the registration
- **Done:** As the owner asked, registering needs two acceptances: Terms and Conditions, and Disclaimer. Each name opens the full text, where it can also be accepted. Free trial and Company have partly different texts, so switching between them clears both acceptances. The texts are drafts.
- **Files created:** `lib/features/auth/view/legal_texts.dart`
- **Files changed:** `lib/features/auth/view/registration_screen.dart`, `test/features/auth/registration_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 116 of 116 tests pass; pictures of the page and both texts at computer size, and of the page at phone size. **Not verified:** the running macOS app, which was not rebuilt; Android and iOS; the texts by a lawyer.

### 2026-12-30 03:31 IST: New registration page
- **Done:** The owner chose the light sample design for registration. Free trial and Company are now one page with both choices side by side; switching keeps what was typed. The country is chosen from a list, and the terms must be accepted. The page uses the owner's logo and the light theme of the server screens. The login screen looks the same as in the entry below, and its code is the earlier code plus the two buttons. Still nothing is sent or saved.
- **Files created:** `lib/features/auth/view/countries.dart`
- **Files changed:** `lib/features/auth/view/registration_screen.dart`, `lib/features/auth/view/server_login_screen.dart`, `test/features/auth/registration_test.dart`, `CLAUDE.md`
- **Files deleted:** `lib/features/auth/view/auth_widgets.dart` (no longer needed)
- **Verified:** `flutter analyze` has no issues; 115 of 115 tests pass; pictures of the page at computer and phone sizes. **Not verified:** the running macOS app, which was not rebuilt; Android and iOS.

### 2026-12-30 03:26 IST: Free trial and Enterprise registration forms
- **Done:** The login screen keeps its design and login, and has two new buttons: "Start free trial" and "Register as Enterprise". Each opens a form in the same style, which checks its fields and then says that registration opens soon. As the owner asked, database and logic come later, so nothing is sent or saved. The design shared by login and registration moved to its own file. The owner's plan for companies, roles, trials and a web panel is now in the Roadmap.
- **Files created:** `lib/features/auth/view/auth_widgets.dart`, `lib/features/auth/view/registration_screen.dart`, `test/features/auth/registration_test.dart`
- **Files changed:** `lib/features/auth/view/server_login_screen.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 114 of 114 tests pass; pictures of the screens at computer and phone sizes. **Not verified:** the running macOS app, which was not rebuilt; Android and iOS.

### 2026-12-29 02:41 IST: Selecting and right-click in the terminal
- **Done:** The owner's screenshot showed a coloured block over empty lines that could not be used. The selection stayed in its place after the screen was cleared; it now goes when its text is gone. New right-click menu: Copy, Paste, Select all, Clear output. Copying empty lines no longer replaces what was copied before, "Select all" includes what has scrolled away, and typing works again after one click. In the Package Installer, each folder choice now says what the folder is for, and programs that can't go to a chosen folder say so.
- **Files created / deleted:** none
- **Files changed:** `lib/features/terminal/view/terminal_tab_view.dart`, `lib/features/installer/view/location_picker.dart`, `lib/features/installer/view/install_form.dart`, `test/features/terminal/terminal_test.dart`, `CLAUDE.md`
- **Verified:** the leftover selection was reproduced in a test and is gone; `flutter analyze` has no issues; 104 of 104 tests pass; pictures of the menu and the folder choice with sample data. The owner's screenshot shows the folders of a Docker installation in `/opt/docker-data` on the AWS server. **Not verified:** the mouse in the macOS app itself; whether Docker runs on the AWS server; Android and iOS.

### 2026-12-29 02:05 IST: Free up space, choice of folder and Java path
- **Done:** The owner took the memory warning for a disk warning and asked for a way out when space runs short. The two are now worded differently. New: "Free up space"; a choice of disk and new folder, with the disk with the most space recommended and preselected when the main disk is too full; a disk and folder for swap, and a question before installing without it on a server with little memory. As the owner added, installing Java sets `JAVA_HOME` and `PATH`, and the app shows the folder of Java and the file with the path.
- **Files created:** `lib/features/installer/model/server_disk.dart`, `lib/features/installer/view/location_picker.dart`, `lib/features/installer/view/free_space_dialog.dart`
- **Files changed:** in `lib/features/installer/`: `model/server_package.dart`, `data/install_scripts.dart`, `data/package_installer.dart`, `view_model/installer_view_model.dart` and its generated file, and in `view/`: `install_form.dart`, `installer_tab.dart`, `installer_widgets.dart`, `job_progress.dart`, `uninstall_dialog.dart`; `test/features/installer/installer_test.dart`, `test/support/fake_installer.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 101 of 101 tests pass; download addresses and checksums of Java and Node.js checked; the new scripts run on this Mac with stand-in Linux commands, including damaged downloads, occupied folders and uninstalling; pictures of the screens with sample data. The owner's screenshot shows the server check working on the AWS server. **Not verified:** installing, swap, folders and clean-up on a real server, including SELinux on Red Hat and Docker's data on a second disk; Android and iOS; the macOS app was not rebuilt.

### 2026-12-29 01:41 IST: Package Installer
- **Done:** Built from the owner's design, with a menu item "Package Installer": install and, as the owner added, uninstall nine programs; features are listed in Feature status. Server, user and system are read from the server instead of typed in. Before uninstalling, the app shows every package that would go. The swap option is there because an installation on the owner's small server was killed for lack of memory. Checking for root rights and reading server output moved from Services & Logs to `core`, as two features now use them.
- **Files created:** `lib/core/ssh/root_shell.dart`, `lib/core/ssh/server_text.dart`; in `lib/features/installer/`: `model/server_package.dart`, `data/install_scripts.dart`, `data/package_installer.dart`, `view_model/installer_view_model.dart` and its generated file, and in `view/`: `installer_screen.dart`, `installer_tab.dart`, `installer_widgets.dart`, `install_form.dart`, `job_progress.dart`, `uninstall_dialog.dart`; `test/features/installer/installer_test.dart`, `test/support/fake_installer.dart`
- **Files changed:** `lib/core/storage/local_files.dart`; in `lib/features/`: `services/data/server_services.dart`, `services/data/log_parser.dart`, `files/view_model/file_manager_view_model.dart`, `servers/view/server_tabs.dart`, `dashboard/view/dashboard_sidebar.dart`, `workspace/view/workspace_bar.dart`, `workspace/view/workspace_host.dart`, `workspace/view_model/workspace_view_model.dart`; `test/support/fake_files.dart`, `test/support/fake_services.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 96 of 96 tests pass; package names and Docker's download addresses checked in the public repositories; every install and uninstall script run on this Mac with stand-ins for `apt`, `dnf` and `systemctl`; starting, following and reconnecting to a job with real processes; pictures of the screens with sample data at computer and phone sizes. **Not verified:** any real Linux server, so no program has really been installed or removed yet; Fedora's package names; Android and iOS; the macOS app was not rebuilt.

### 2026-12-29 01:19 IST: Switching between server screens confirmed by the owner
- **Done:** The owner tried it and answered "its working", so it is now Done. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** by the owner. **Not verified:** Android and iOS.

### 2026-12-29 01:15 IST: Switch between server screens without closing them
- **Done:** The owner asked to leave the terminal for another screen and return to the same work. Terminal, File Manager, Server Activity and Services & Logs now stay open in the background, with a bar at the bottom to switch. The back arrow and a phone's back button keep them open. Connect, Files, Activity and Services & Logs in Server List show the server's open tab, or add one. Keys typed elsewhere don't reach a hidden terminal, and typing works at once after returning. The question before leaving a screen is gone, as nothing is lost any more; closing a connected tab still asks.
- **Files created:** in `lib/features/workspace/`: `view_model/workspace_view_model.dart` and its generated file, and in `view/`: `workspace_host.dart`, `workspace_bar.dart`, `open_window.dart`; `test/features/workspace/workspace_test.dart`
- **Files changed:** `lib/main.dart`; in `lib/features/`: `servers/view/server_tabs.dart`, `servers/view/server_picker_dialog.dart`, `servers/view/server_list_screen.dart`, `dashboard/view/dashboard_sidebar.dart`, `dashboard/view/dashboard_mobile.dart`, `terminal/view/terminal_screen.dart`, `files/view/file_manager_screen.dart`, `activity/view/activity_screen.dart`, `services/view/services_screen.dart`; the tests of terminal, files, activity, services and dashboard; `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 85 of 85 tests pass; tried in a browser with sample data at computer and phone sizes. **Not verified:** the macOS app and a real server; the back button on a real Android phone; iOS.

### 2026-12-29 01:03 IST: Services & Logs confirmed by the owner
- **Done:** The owner tested Services & Logs on the AWS server and answered "it works", so it is now Done. The suggested test was a small service made for it: start, stop, restart, log and a failure on purpose. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** by the owner, on Red Hat Enterprise Linux 9. **Not verified:** which of the suggested steps were tried; downloading a log and the log files of nginx, MySQL and similar on a real server; Android and iOS.

### 2026-12-29 00:39 IST: Services & Logs
- **Done:** Built the service list and live logs; features are listed in Feature status. It opens from the menu, where one item replaces "Logs" and "Services", from Server List and from both cards on the mobile dashboard. Stop and restart ask first, and a service that doesn't start offers its log. Nothing is installed on the server. Saving to the user's device moved to `core`, as two features now use it.
- **Files created:** in `lib/features/services/`: `model/server_service.dart`, `data/server_services.dart`, `data/log_parser.dart`, `view_model/services_view_model.dart` and `view_model/log_view_model.dart` with their generated files, and in `view/`: `services_screen.dart`, `services_tab.dart`, `service_table.dart`, `log_screen.dart`; `test/features/services/services_test.dart`, `test/support/fake_services.dart`
- **Files moved:** `lib/features/files/data/local_files.dart` to `lib/core/storage/local_files.dart`
- **Files changed:** `lib/features/dashboard/view/dashboard_sidebar.dart`, `lib/features/dashboard/view/dashboard_mobile.dart`, `lib/features/servers/view/server_card.dart`, `lib/features/servers/view/server_list_screen.dart`, `lib/features/files/view_model/file_manager_view_model.dart`, `test/support/fake_files.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 78 of 78 tests pass, with sample answers in the format of systemd; over real SSH to a temporary server on this Mac, with a stand-in for `journalctl`: a live log, a followed file, a download of 200,000 lines, and that nothing keeps running on the server afterwards; screens viewed in a browser with sample data at two sizes. **Not verified:** any real Linux server, so also real `systemctl`, `journalctl` and `sudo`; Android and iOS; the macOS app was not rebuilt.

### 2026-12-29 00:23 IST: Less delay when typing in the terminal
- **Done:** The owner reported lag while typing. dartssh2 opens its connection with small packets held back until the server confirms the one before (Nagle's algorithm). The app now opens the connection itself with this turned off (`TCP_NODELAY`), as other SSH programs do. File Manager and Server Activity use the same connection.
- **Files created:** `lib/core/ssh/direct_socket.dart`, `test/core/direct_socket_test.dart`
- **Files changed:** `lib/core/ssh/ssh_service.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** two small packets sent quickly to a public Amazon address in `us-east-1` were answered after about 410 ms before and 240 ms with the setting; `flutter analyze` has no issues; 68 of 68 tests pass, and the new one fails without the fix; login, typing and long output over real SSH to a temporary server on this Mac. **Not verified:** typing on the owner's AWS server; the running macOS app needs a restart.

### 2026-12-28 16:26 IST: First check of the five agents
- **Done:** Gave each project agent one short read-only task; all five completed it. Until now no agent had been used: everything below was built in the main session. Architect: the import rules of the architecture are kept. Backend: every server endpoint checks the owner; the backend was not running. Frontend: every menu item without "Soon" opens a screen; two gaps on mobile, now in Known issues. Security: the AWS key is still tracked and bundled, `.gitignore` has no rule for keys, and `lib/` logs no secrets. No app code changed.
- **Files created / deleted:** none
- **Files changed:** `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues and 67 of 67 tests pass, which also covers the button font change of 2026-12-27. **Not verified:** the agents on a real building task.

### 2026-12-27 04:17 IST: Button font in Server List
- **Done:** The buttons in Server List now use the app's font setting, like the rest of the screen. A branding video was started and then dropped at the owner's request; nothing of it is left in the project.
- **Files created / deleted:** none
- **Files changed:** `lib/features/servers/view/server_list_screen.dart`, `CLAUDE.md`
- **Verified:** `flutter analyze` has no issues. **Not verified:** the tests were stopped before they finished, so they still need a run after this change; the macOS app was not rebuilt.

### 2026-12-27 03:49 IST: New Server List design
- **Done:** Rebuilt Server List from the owner's design: a header with back, the number of servers and Refresh; cards side by side (one per row on phones) with a blue top edge, labelled details and Connect, Files and Activity; and a dashed "+ Add server" card instead of the floating button. Missing details show "Not set"; tags are shown only when there are any. What the buttons do is unchanged. The design's font is not bundled, so the platform's default font is used.
- **Files created:** `lib/features/servers/view/server_card.dart`
- **Files changed:** `lib/features/servers/view/server_list_screen.dart`, `test/features/servers/servers_test.dart`, `test/features/auth/auth_test.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 67 of 67 tests pass; viewed in a browser with sample data at computer and phone sizes. **Not verified:** Android and iOS; the macOS app was not rebuilt, as the owner had it open.

### 2026-12-27 03:31 IST: Server Activity
- **Done:** Built live monitoring; features are listed in Feature status. It opens from the menu (formerly "Monitoring"), from an Activity button in Server List and from the mobile dashboard, where the Files card now works too. Nothing is installed on the server. A process is stopped only after confirmation and after checking that it is still the same one. Charts are drawn by the app, without a new package. Asking for a server, connecting and the connecting view are now shared with the File Manager.
- **Files created:** in `lib/features/activity/`: `model/server_activity.dart`, `data/activity_reader.dart`, `view_model/activity_view_model.dart` and its generated file, and in `view/`: `activity_screen.dart`, `activity_tab.dart`, `activity_cards.dart`, `live_chart.dart`, `process_table.dart`, `activity_theme.dart`; `lib/features/servers/view_model/server_connector.dart`, `lib/features/servers/view/server_connecting_view.dart`; `test/features/activity/activity_test.dart`, `test/support/fake_activity.dart`
- **Files changed:** `lib/features/dashboard/view/dashboard_sidebar.dart`, `lib/features/dashboard/view/dashboard_mobile.dart`, `lib/features/servers/view/server_list_screen.dart`, `lib/features/servers/view/server_picker_dialog.dart`, `lib/features/files/view/file_manager_screen.dart`, `lib/features/files/view/file_manager_tab.dart`, `lib/features/files/view_model/file_manager_view_model.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 66 of 66 tests pass, with sample output in the format of Ubuntu; the server commands run in `dash`, the shell of Ubuntu; screens viewed in a browser with moving sample data at two sizes. **Not verified:** any real Linux server, including AWS; Android and iOS; the macOS app was not rebuilt, as the owner had it open.

### 2026-12-27 03:13 IST: Rename, move and extract in the File Manager
- **Done:** Files and folders the user created can be renamed and moved to another folder, from a menu in each row. Linux system files, hidden settings in the home folder and other users' files don't offer this. "Upload zip" uploads a zip file and extracts it into a new folder; "Extract here" does the same for an archive already on the server. Nothing existing is replaced. The app points out when a cron job uses the old path.
- **Files created:** `lib/features/files/view/move_dialog.dart`
- **Files changed:** in `lib/core/ssh/`: `remote_files.dart`, `sftp_files.dart`, `ssh_service.dart`; in `lib/features/files/`: `data/server_files.dart`, `data/local_files.dart`, `view_model/file_manager_view_model.dart` and its generated file, `view/file_dialogs.dart`, `view/file_manager_tab.dart`, `view/file_table.dart`; `test/features/files/file_manager_test.dart`, `test/support/fake_files.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 57 of 57 tests pass; over real SSH to a temporary server on this Mac: rename, move, extracting .zip and .tar.gz, password-protected, damaged and unsafe zips; macOS builds; screens viewed in a browser with sample data. **Not verified:** the AWS server or any Linux server, "Upload zip" with the real file window, Android and iOS.

### 2026-12-27 02:54 IST: File Manager
- **Done:** Built the File Manager from the owner's design. The menu asks for a server, then opens its files in tabs, like the terminal; Server List has a Files button too. Features are listed in Feature status. Saving a file warns if someone else changed it meanwhile. The tabs, server picker and connection widgets are now shared with the terminal. Files can be saved from the macOS app (new file permission).
- **Files created:** in `lib/core/`: `ssh/connection_status.dart`, `ssh/remote_files.dart`, `ssh/sftp_files.dart`, `widgets/connection_widgets.dart`; `lib/features/servers/view/server_tabs.dart`; in `lib/features/files/`: `model/cron_job.dart`, `model/file_details.dart`, `data/server_files.dart`, `data/local_files.dart`, `view_model/file_manager_view_model.dart` and its generated file, and in `view/`: `file_manager_screen.dart`, `file_manager_tab.dart`, `folder_tree.dart`, `file_table.dart`, `cron_section.dart`, `file_dialogs.dart`, `text_editor_screen.dart`, `files_theme.dart`; `test/features/files/file_manager_test.dart`, `test/features/files/cron_job_test.dart`, `test/support/fake_files.dart`
- **Files moved** to `lib/features/servers/view/`: `terminal_tab_bar.dart` as `server_tab_bar.dart`, `new_tab_dialog.dart` as `server_picker_dialog.dart`
- **Files changed:** `lib/core/ssh/ssh_service.dart`, `lib/features/dashboard/view/dashboard_sidebar.dart`, `lib/features/servers/view/server_list_screen.dart`, `lib/features/servers/view/servers_theme.dart`; in `lib/features/terminal/`: `view/terminal_screen.dart`, `view/terminal_tab_view.dart`, `view/terminal_theme.dart`, `view/terminal_widgets.dart`, `view_model/terminal_view_model.dart` and its generated file; `macos/Runner/DebugProfile.entitlements`, `macos/Runner/Release.entitlements`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 52 of 52 tests pass; over real SSH to a temporary server on this Mac: folders, files, scripts, a 20 MB upload and download, zip, delete, missing permissions, unusual names, a connection lost midway, and cron jobs with a stand-in `crontab`; macOS builds; screens viewed in a browser with sample data at two sizes. **Not verified:** the AWS server or any Linux server, the save and upload windows in the macOS app, .tar.gz downloads, Android and iOS.

### 2026-12-27 02:21 IST: No more repeated keychain prompts on macOS
- **Done:** macOS asked for the keychain password again after every rebuild, because the app is not signed with an Apple certificate. Server identities, which are public, moved from the keychain to the app's settings; each server is therefore treated as new once more. macOS development builds keep the login in memory only, so they ask for login at each start. Release builds are unchanged.
- **Files created:** `test/core/known_hosts_test.dart`
- **Files changed:** `lib/core/ssh/known_hosts.dart`, `lib/core/storage/session_store.dart`, `test/core/ssh_key_file_test.dart`, `test/features/auth/auth_test.dart`, `pubspec.yaml`, `pubspec.lock`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `CLAUDE.md`
- **Files deleted:** `lib/core/storage/secure_storage.dart` (merged back into `session_store.dart`)
- **Verified:** `flutter analyze` has no issues; 35 of 35 tests pass; the rebuilt macOS app starts without a prompt. The owner confirmed that the terminal works. **Not verified:** logging in and connecting to a server in the rebuilt macOS app.

### 2026-12-27 02:12 IST: Full interactive terminal
- **Done:** The terminal is now a real interactive shell, so full-screen programs (`vi`, `top`), password prompts, Tab completion, shell history, aliases, colours and Ctrl keys work. Before, each command ran alone without a terminal, which is why `vi` failed. You type in the terminal itself; the separate command box, Stop button and `ll` workaround are gone. Phones get a row with Esc, Tab, Ctrl, arrows and Paste. Copy and paste: Cmd+C and Cmd+V on Apple devices, Ctrl+Shift+C and Ctrl+Shift+V elsewhere. The app asks before closing a connected tab. Added the `xterm` package.
- **Files created:** none
- **Files changed:** `lib/core/ssh/ssh_service.dart`; in `lib/features/terminal/`: `view/terminal_screen.dart`, `view/terminal_tab_view.dart`, `view/terminal_widgets.dart`, `view/terminal_theme.dart`, `view_model/terminal_view_model.dart` and its generated file; `test/core/ssh_output_test.dart`, `test/features/terminal/terminal_test.dart`, `test/support/test_app.dart`, `pubspec.yaml`, `pubspec.lock`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** over real SSH to a temporary server on this Mac: a file edited and saved in `vi`, `top`, Ctrl+C, a hidden password prompt, resizing, 100,000 lines of output, `exit`; `flutter analyze` has no issues; 33 of 33 tests pass; macOS builds; typing and layout checked in a browser with sample data. **Not verified:** the AWS server, typing in the macOS app itself, `sudo` with a password, Android and iOS.

### 2026-12-27 01:57 IST: Terminal tabs for several servers
- **Done:** The terminal has tabs, so several servers can be used at the same time. **+** offers the saved servers or entering another one by hand; the same server can be opened twice. Each tab has its own connection, output, folder and history, and keeps running in the background. The app asks before closing a tab with a running command, and before leaving with several servers connected.
- **Files created:** in `lib/features/terminal/view/`: `terminal_tab_view.dart` (one tab, moved from the screen), `terminal_tab_bar.dart`, `new_tab_dialog.dart`
- **Files changed:** in `lib/features/terminal/`: `view/terminal_screen.dart`, `view/terminal_theme.dart`, `view/terminal_widgets.dart`, `view_model/terminal_view_model.dart`; `test/features/terminal/terminal_test.dart`, `test/support/test_app.dart`, `CLAUDE.md`
- **Files deleted:** none
- **Verified:** `flutter analyze` has no issues; 31 of 31 tests pass, including two servers connected at once on wide and phone sizes; tabs viewed in a browser with sample data. The owner's screenshot shows a stored key connecting to the AWS server. **Not verified:** two real servers at once, Android and iOS; the macOS app was not rebuilt, as the owner had it open.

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
