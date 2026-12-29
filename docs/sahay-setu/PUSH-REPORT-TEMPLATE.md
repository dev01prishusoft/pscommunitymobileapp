# Push Report: <CHUNK-ID> <Title>

> Copy to `docs/sahay-setu/reports/<CHUNK-ID>.md`. Put evidence files in `reports/evidence/<CHUNK-ID>/`.
> Result values: PASS, FAIL, NOT RUN, N/A.

## 1. Summary

| Item | Value |
|---|---|
| Project | pscommunitymobileapp |
| Chunk | |
| Branch / pull request | |
| Commit reviewed | |
| Author | |
| Date | |
| Environment and build | |
| Overall result | READY / BLOCKED |

## 2. What was delivered

<Two or three sentences.>

| File or component | Change |
|---|---|
| | Added / Modified / Deleted |

**Not included or changed from the plan:** None

**API contract changed:** No / Yes (link the updates in the other repositories)

## 3. Gate summary

| Gate | Result | Evidence |
|---|---|---|
| Automated checks | | Section 4 |
| AI model 1 | | Section 5 |
| AI model 2 | | Section 5 |
| AI model 3 | | Section 5 |
| Manual verification | | Section 6 |
| Native + English | | Section 7 |
| Security check | | Section 8 |
| Code review | | Section 9 |

## 4. Automated checks

| Command | Result | Output summary or log link |
|---|---|---|
| `dart format --set-exit-if-changed lib/features/sahay_setu test` | | |
| `flutter analyze --no-fatal-infos` | | |
| `flutter test` | | |
| `flutter build apk --debug` | | |

Tests added: 0 · Total passed: 0 · Failed: 0

## 5. AI verification

| # | Model and version | Date | Commit | Critical | High | Medium | Low | Result |
|---|---|---|---|---|---|---|---|---|
| 1 | | | | | | | | |
| 2 | | | | | | | | |
| 3 | | | | | | | | |

### Findings

| ID | Model # | Severity | File:line | Finding | Resolution (Fixed in commit / Rejected: reason) |
|---|---|---|---|---|---|
| F1 | | | | | |

**Could not be verified by AI:** None

## 6. Manual verification

Tested by: ______ · Device or browser: ______ · Test accounts (roles only): ______

| # | Step | Expected | Actual | Result | Evidence |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |

### Regression

| Existing area checked | Result |
|---|---|
| | |

## 7. Native + English

| Check | English | Native (language: __) |
|---|---|---|
| All new text translated | | |
| Data from API in the right language | | |
| Layout holds with long text | | |
| Search and validation work | | |

## 8. Security check

| ID | Check | Result | Notes |
|---|---|---|---|
| S0 | Chunk focus: <copy from the chunk> | | |
| S1 | Routes are protected by `AuthGuard` and `ModuleGuard`. | | |
| S2 | Actions and admin UI follow server-provided permissions. | | |
| S3 | Push payload values are validated before use. | | |
| S4 | State is cleared on logout and account switch. | | |
| S5 | No content, tokens or personal data in logs, crash reports or local storage. | | |
| S6 | Only the shared `ApiClient` is used, so auth, pinning and language interceptors apply. | | |
| S7 | Retries cannot create duplicates. | | |
| S8 | Malformed JSON and unknown codes do not crash the app. | | |
| S9 | User text is not opened as a link or in a web view automatically. | | |
| S10 | Mock data is unreachable in release. | | |
| S11 | No new package without approval. | | |

## 9. Code review

| Reviewer | Date | Decision | Comments |
|---|---|---|---|
| | | Approved / Changes requested | |

## 10. Risks and follow-ups

| Item | Impact | Owner | Target chunk |
|---|---|---|---|
| None | | | |

**Deployment notes** (scripts, config, order): None

**Rollback:** <how to undo this chunk>

## 11. Sign-off

| Role | Name | Date |
|---|---|---|
| Developer | | |
| Reviewer | | |
