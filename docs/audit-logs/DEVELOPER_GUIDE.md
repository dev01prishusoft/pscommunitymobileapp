# App Activity Audit: Mobile app developer guide

Repository `dev01prishusoft/pscommunitymobileapp` · branch `feature/audit-logs` · Flutter, GetX, Dio

## 1. Tasks

| ID | Task | Depends on |
|---|---|---|
| M1 | Device identity | - |
| M2 | Send device headers | M1, A3 |
| M3 | Login and logout still correct | M2 |
| M4 | Tests, store declarations and release | M1-M3 |

## 2. Rules for every task

1. **Old apps must keep working.** New device headers are optional: `X-Device-Id`, `X-Device-Model`, `X-Platform` (Android, iOS, Web), `X-OS-Version`, `X-App-Version`.
2. **API versioning.** Do not change the request, response, status code or behaviour of an existing v1 API. If a task cannot be done without that, stop, add a v2 endpoint (`Controllers/V2`, `[ApiVersion("2.0")]`), leave v1 as it is, and tell the manager. No task here is expected to need v2: the report APIs are new and the headers are optional.
3. User and Samaj come from the login token, never from the request.
4. No passwords, tokens or real members' data in code, logs, commits, screenshots or AI prompts.
5. One task per commit. Start the message with the task ID, for example `A3: record app activity`.

## 3. What this project depends on

- The API repository holds the screen design (`docs/audit-logs/activity-report-design.html`) and the API developer guide, on the same branch name.
- Task IDs starting with A are API tasks; finish those first where a task depends on one.
- The app only sends device headers. There are no report screens in the app, and no existing API call changes.
- Until users install the new version, the report shows their device as Unknown.

## 4. How to finish a task

**This repository is public.** Never commit screenshots, logs, AI review output or the task report here. They go in the private API repository `dev01prishusoft/EnterpriseApi`, branch `feature/audit-logs`, folder `docs/audit-logs/mobile/`. No access? Send the files to the API developer. Only code is committed here.

1. **Build.** New AI session. Paste the context block, then the task's build prompt. Read the diff, run `flutter analyze; flutter test`, commit.
2. **AI verify.** Same or new session: paste the verify prompt. It must show a test or command output for each criterion. Save its answer to `docs/audit-logs/mobile/evidence/<task>/ai-verify.md` (API repository).
3. **AI review.** A **new** session, preferably a different model, so it has not seen the build reasoning. Paste the review prompt. Save the answer to `evidence/<task>/ai-review.md`. Fix every High or Critical finding and review again.
4. **Manual QA.** A person runs each case on test data and saves a screenshot or log as `evidence/<task>/qa-<case number>.png` (or `.txt`). Blur anything personal.
5. **Report.** Fill the task in `docs/audit-logs/mobile/task-report.json` (API repository): commit hash of the code, model names, results (`pass` or `fail`), dates, tester name and evidence paths relative to `docs/audit-logs/mobile/`. Commit them in the API repository and push; push the code here.

A task is done only when all of these pass. Never record `pass` for something that was not run.

### Context block (paste first in every AI session)

```text
Project: Mobile app (Flutter, GetX, Dio), repository dev01prishusoft/pscommunitymobileapp, branch feature/audit-logs.
Feature: App Activity audit: which users use the app, device, IP address, last used time, date filters, Excel/PDF.
Read docs/audit-logs/DEVELOPER_GUIDE.md before changing anything.
Rules: follow existing code patterns; do not change existing API contracts; user and Samaj come from the token;
never log passwords or tokens; change only what the task needs; say clearly what you did not test.
```

## 5. Task details

### M1. Device identity

Depends on: -

Files: `new lib/core/utils/device_identity.dart`, `pubspec.yaml`

**Build prompt**

```text
Implement task M1: Device identity.
- Create a random ID once and keep it in flutter_secure_storage. Logout does not delete it.
- Read model and OS with device_info_plus (new dependency) and the version with the existing package_info_plus.
- Reuse the UUID generator in lib/features/advertisement/services/sdui_ad_service.dart by moving it to a shared file.
- Do not collect IMEI, serial number, advertising ID, contacts or location.
List the files you changed and anything you could not test.
```

**Verify prompt**

```text
Verify task M1 (Device identity) on the current branch. For each criterion answer PASS, FAIL or NOT TESTED
with the command output, test name or file and line that proves it. Do not mark PASS from reading code alone when it can be run.
- The ID is the same after restart and after logout.
- Android, iOS and web builds return values or 'unknown', never crash.
```

**Review prompt (new session)**

```text
Review only the commits for task M1 (Device identity); find them with git log. Do not fix anything.
Report each finding with severity (Critical, High, Medium, Low), file, line and a concrete failure case.
Check: security, Samaj data isolation, personal data exposure, existing behaviour broken, error handling, performance.
Pay special attention to:
- Hardware identifiers collected.
- Advertisement session IDs changed by the refactor.
End with the count of open Critical and High findings.
```

**Manual QA**

| Case | Steps | Expected |
|---|---|---|
| 1 | Note the ID, restart the app, log out and in. | Same ID each time. |
| 2 | Run on one Android and one iOS device. | Correct model, OS and app version. |

### M2. Send device headers

Depends on: M1, A3

Files: `new lib/core/network/device_headers_interceptor.dart`, `lib/core/network/api_client.dart`

**Build prompt**

```text
Implement task M2: Send device headers.
- Add X-Device-Id, X-Device-Model, X-Platform (Android / iOS / Web), X-OS-Version and X-App-Version on both Dio instances (normal and refresh).
- Strip non-ASCII characters and limit length; Dio rejects some characters in headers.
- Read the values once and cache them. If reading fails, send the request without them.
List the files you changed and anything you could not test.
```

**Verify prompt**

```text
Verify task M2 (Send device headers) on the current branch. For each criterion answer PASS, FAIL or NOT TESTED
with the command output, test name or file and line that proves it. Do not mark PASS from reading code alone when it can be run.
- Headers are on login, refresh and normal calls.
- A failure in device info never blocks or delays a request.
```

**Review prompt (new session)**

```text
Review only the commits for task M2 (Send device headers); find them with git log. Do not fix anything.
Report each finding with severity (Critical, High, Medium, Low), file, line and a concrete failure case.
Check: security, Samaj data isolation, personal data exposure, existing behaviour broken, error handling, performance.
Pay special attention to:
- Plugin call on every request.
- Headers sent to hosts other than our API.
End with the count of open Critical and High findings.
```

**Manual QA**

| Case | Steps | Expected |
|---|---|---|
| 1 | Sign in and browse with a debug proxy. | Five headers on every API call, including token refresh. |
| 2 | Check the report after use (needs A5). | Your device shows the right model and last used time. |
| 3 | Turn off the network, reopen, turn it on. | App behaves as before. |

### M3. Login and logout still correct

Depends on: M2

Files: `lib/features/auth/repositories/auth_repository_impl.dart`, `lib/core/auth/auth_state.dart`

**Build prompt**

```text
Implement task M3: Login and logout still correct.
- Keep the existing deviceToken and deviceType login fields unchanged.
- Confirm logout still calls member-revoke-token with tokenUniqueId.
- No screen changes: reports are on the web only.
List the files you changed and anything you could not test.
```

**Verify prompt**

```text
Verify task M3 (Login and logout still correct) on the current branch. For each criterion answer PASS, FAIL or NOT TESTED
with the command output, test name or file and line that proves it. Do not mark PASS from reading code alone when it can be run.
- Login, silent refresh, logout and push notifications behave as before.
```

**Review prompt (new session)**

```text
Review only the commits for task M3 (Login and logout still correct); find them with git log. Do not fix anything.
Report each finding with severity (Critical, High, Medium, Low), file, line and a concrete failure case.
Check: security, Samaj data isolation, personal data exposure, existing behaviour broken, error handling, performance.
Pay special attention to:
- Changed request bodies on existing APIs.
- Device ID cleared at logout.
End with the count of open Critical and High findings.
```

**Manual QA**

| Case | Steps | Expected |
|---|---|---|
| 1 | Sign in, leave the app past token expiry, use it again. | Stays signed in. |
| 2 | Send a push notification, then log out and send another. | Received while signed in; not after logout. |

### M4. Tests, store declarations and release

Depends on: M1-M3

Files: `new test/`, `pubspec.yaml (version)`, `store listings`

**Build prompt**

```text
Implement task M4: Tests, store declarations and release.
- Add unit tests for header cleaning and the saved ID (there is no test folder yet).
- Run flutter analyze and flutter test.
- Update Google Play Data safety and Apple App Privacy to declare the device ID and IP use.
- Raise the app version and build release packages. Older app versions keep working, so no forced update.
List the files you changed and anything you could not test.
```

**Verify prompt**

```text
Verify task M4 (Tests, store declarations and release) on the current branch. For each criterion answer PASS, FAIL or NOT TESTED
with the command output, test name or file and line that proves it. Do not mark PASS from reading code alone when it can be run.
- No new analyzer issues.
- Tests pass.
- Release builds succeed.
```

**Review prompt (new session)**

```text
Review only the commits for task M4 (Tests, store declarations and release); find them with git log. Do not fix anything.
Report each finding with severity (Critical, High, Medium, Low), file, line and a concrete failure case.
Check: security, Samaj data isolation, personal data exposure, existing behaviour broken, error handling, performance.
Pay special attention to:
- Local build file changes committed by accident (android/app/build.gradle.kts).
End with the count of open Critical and High findings.
```

**Manual QA**

| Case | Steps | Expected |
|---|---|---|
| 1 | Run flutter analyze and flutter test. | Output saved; no new failures. |
| 2 | Install the release build over the current store version. | User stays signed in and the app works. |
| 3 | Screenshot both store privacy declarations. | Device ID and IP are declared. |
