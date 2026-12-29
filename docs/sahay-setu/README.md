# Sahay Setu: Mobile Developer Guide

Project: `pscommunitymobileapp` · Stack: Flutter, GetX, Dio, ScreenUtil, Firebase Messaging

This guide breaks the Mobile work for Sahay Setu into 17 small chunks. Each chunk is built, verified and reported on its own before it is pushed.

## Getting started

```bash
git fetch origin
git checkout feature/sahay-setu
```

`feature/sahay-setu` is the shared branch for this module. It was created from `main`.

## Documents

| File | Contents |
|---|---|
| [01-SHARED-RULES.md](01-SHARED-RULES.md) | Scope, business rules, language design, default data |
| [02-API-CONTRACT.md](02-API-CONTRACT.md) | Endpoints and payloads shared by all teams |
| [03-DESIGN.md](03-DESIGN.md) | Mobile structure and technical decisions |
| [04-CHUNKS-1-SCREENS.md](04-CHUNKS-1-SCREENS.md) | Phase 5a: Screens on mock data |
| [05-CHUNKS-2-INTEGRATION.md](05-CHUNKS-2-INTEGRATION.md) | Phase 5b: Integration |
| [QUALITY-GATE.md](QUALITY-GATE.md) | Checks required before every push |
| [PUSH-REPORT-TEMPLATE.md](PUSH-REPORT-TEMPLATE.md) | Report to fill in for every push |
| [TEST-CASES.md](TEST-CASES.md) | Acceptance tests |

Reference prototype: `prototype/sahay-setu-mobile.html`.

## How to work on a chunk

1. Pick the next chunk whose dependencies are done.
2. Create a branch from `feature/sahay-setu`, such as `feature/sahay-setu-mob-01`.
3. Build only what the chunk lists.
4. Run the checks in [QUALITY-GATE.md](QUALITY-GATE.md): automated checks, three AI reviews, manual verification, human code review and security check.
5. Copy `PUSH-REPORT-TEMPLATE.md` to `reports/<CHUNK-ID>.md`, fill it in and commit it with the work.
6. Push, open a pull request into `feature/sahay-setu` and update the tracker below.

When the whole module is accepted, open one pull request from `feature/sahay-setu` into `main`.

## Prompt to start an AI coding session

```text
You are working in pscommunitymobileapp (Flutter, GetX, Dio, ScreenUtil, Firebase Messaging).
Read docs/sahay-setu/README.md, 01-SHARED-RULES.md, 02-API-CONTRACT.md and 03-DESIGN.md.
Implement only chunk <CHUNK-ID>.
- Follow the existing code referenced in 03-DESIGN.md. Read it before writing.
- Support native language and English as described in 01-SHARED-RULES.md section 4.
- Do not add anything listed as out of scope. Do not change unrelated files.
- If the contract or an existing API does not match these docs, stop and tell me.
- Finish by running the commands in QUALITY-GATE.md and show the real output.
```

## Tracker

Status values: Not started, In progress, In review, Done, Blocked, Skipped.

| Chunk | Title | Depends on | Status | Report |
|---|---|---|---|---|
| MOB-01 | Foundation | — | Not started | |
| MOB-02 | Models and mock repository | MOB-01 | Not started | |
| MOB-03 | Home tile and badge (S01) | MOB-02 | Not started | |
| MOB-04 | Feed (S02, S09, S15–S17) | MOB-03 | Not started | |
| MOB-05 | Filter and sort (S03) | MOB-04 | Not started | |
| MOB-06 | Raise and edit request (S04) | MOB-04 | Not started | |
| MOB-07 | Detail and discussion (S05, S18) | MOB-04 | Not started | |
| MOB-08 | Owner actions (S06–S08, S10, S11) | MOB-07 | Not started | |
| MOB-09 | Notifications (S12, S13) | MOB-07 | Not started | |
| MOB-10 | Preferences (S14) | MOB-04 | Not started | |
| MOB-11 | Connect the member API | MOB-10, API-16 | Not started | |
| MOB-12 | Connect inbox and preferences; language and logout | MOB-11, API-18 | Not started | |
| MOB-13 | Push and deep links | MOB-12 | Not started | |
| MOB-14 | Admin manage tab (A01) | MOB-12, API-21 | Not started | |
| MOB-15 | Admin actions (A02–A04) | MOB-14 | Not started | |
| MOB-16 | Polish and accessibility | MOB-13, MOB-15 | Not started | |
| MOB-17 | Joint test and release | MOB-16 | Not started | |

## Release and rollback

Release after the API is live. Keep the module disabled until the store version is available, then enable it for one pilot Samaj. Disabling the module hides the feature without a new release.
