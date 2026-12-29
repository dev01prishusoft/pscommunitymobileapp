# Sahay Setu Mobile: Phase 5a: Screens on mock data

One chunk = one branch = one push or pull request = one report. See `QUALITY-GATE.md`.

## MOB-01: Foundation

**Depends on:** — · **Report:** `reports/MOB-01.md`

**Build**
- Folders, `AppModule.sahaySetu`, routes, DI, base strings.
- Add the first unit test under `test/`.

**Verify**
- [ ] `flutter analyze` and `flutter test` pass.
- [ ] Routes are blocked when the module is off.
- [ ] The tile is hidden when the module is off and appears after SuperAdmin enables it and the app refreshes modules.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Every route has `AuthGuard` and `ModuleGuard`.

## MOB-02: Models and mock repository

**Depends on:** MOB-01 · **Report:** `reports/MOB-02.md`

**Build**
- Models matching `02-API-CONTRACT.md`.
- Repository interface and an in-memory mock with localized master names and switchable errors.

**Verify**
- [ ] Parsing tests for every shape, including nulls and unknown codes.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Mock cannot be selected in release builds.

## MOB-03: Home tile and badge (S01)

**Depends on:** MOB-02 · **Report:** `reports/MOB-03.md`

**Build**
- Add the tile at the end of Quick Access.
- Green badge, hidden at 0, `9+` above 9, also on More when collapsed.

**Verify**
- [ ] Check with and without the home banner.
- [ ] Other tiles behave as before.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** No badge call when the module is off.

## MOB-04: Feed (S02, S09, S15–S17)

**Depends on:** MOB-03 · **Report:** `reports/MOB-04.md`

**Build**
- Three tabs, cards, search, pagination, pull to refresh, skeleton, empty and error states.

**Verify**
- [ ] Each tab keeps correct content.
- [ ] Fast tab switching never shows the wrong list.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Ignore stale responses from an earlier query.

## MOB-05: Filter and sort (S03)

**Depends on:** MOB-04 · **Report:** `reports/MOB-05.md`

**Build**
- Bottom sheet, applied count, reset that keeps search.

**Verify**
- [ ] Combinations work; labels wrap in Gujarati.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Only IDs and codes are sent.

## MOB-06: Raise and edit request (S04)

**Depends on:** MOB-04 · **Report:** `reports/MOB-06.md`

**Build**
- Four fields, approval warning, inline errors, discard prompt, reuse for edit.

**Verify**
- [ ] Default priority preselected.
- [ ] Limits hold for Gujarati text.
- [ ] Double tap creates one request.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** `clientRequestId` is stable across retries.

## MOB-07: Detail and discussion (S05, S18)

**Depends on:** MOB-04 · **Report:** `reports/MOB-07.md`

**Build**
- Detail, paged thread, fixed composer, reply, edit, delete, removed placeholder, profile link.

**Verify**
- [ ] Keyboard does not cover the composer.
- [ ] Failed send keeps the text.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Content is plain text; 404 shows unavailable.

## MOB-08: Owner actions (S06–S08, S10, S11)

**Depends on:** MOB-07 · **Report:** `reports/MOB-08.md`

**Build**
- Quick actions, menu, resolve and close sheet, reopen, delete, moderation banners.

**Verify**
- [ ] Feed reflects each change on return.
- [ ] `OTHER` requires an explanation.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Actions appear only when listed in `allowedActions`.

## MOB-09: Notifications (S12, S13)

**Depends on:** MOB-07 · **Report:** `reports/MOB-09.md`

**Build**
- Inbox, mark read, mark all, deleted-by-admin view, badge sync.

**Verify**
- [ ] Reading the last item clears the home badge.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Opening always reloads from the repository.

## MOB-10: Preferences (S14)

**Depends on:** MOB-04 · **Report:** `reports/MOB-10.md`

**Build**
- Frequency and category selection.

**Verify**
- [ ] Selection persists after reopening; feed is unchanged.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Standard checklist only.
