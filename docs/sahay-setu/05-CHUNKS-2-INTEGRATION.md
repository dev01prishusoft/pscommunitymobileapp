# Sahay Setu Mobile: Phase 5b: Integration

One chunk = one branch = one push or pull request = one report. See `QUALITY-GATE.md`.

## MOB-11: Connect the member API

**Depends on:** MOB-10, API-16 · **Report:** `reports/MOB-11.md`

**Build**
- Endpoints and `SahaySetuRepositoryImpl` for masters, requests and responses.
- Map 403 to S19, 404 to S18, 409 to reload, 429 to a message.

**Verify**
- [ ] All member flows work against the test API.
- [ ] Offline then retry recovers.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** No request content in logs.

## MOB-12: Connect inbox and preferences; language and logout

**Depends on:** MOB-11, API-18 · **Report:** `reports/MOB-12.md`

**Build**
- Remaining member endpoints.
- Reload on language change. Clear state on logout.
- Hand `strings.csv` to the API team.

**Verify**
- [ ] Switching language updates open screens.
- [ ] A second user on the same device sees nothing from the first.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** All Sahay Setu controllers are cleared on logout.

## MOB-13: Push and deep links

**Depends on:** MOB-12 · **Report:** `reports/MOB-13.md`

**Build**
- Handle foreground, background and terminated taps. Refresh the badge on receipt. Route admin events to the admin detail once MOB-14 exists.

**Verify**
- [ ] Each of the three app states opens the right request.
- [ ] Existing notices still open `NoticeChannelPage`.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Validate IDs from the payload; never trust it for access.

## MOB-14: Admin manage tab (A01)

**Depends on:** MOB-12, API-21 · **Report:** `reports/MOB-14.md`

**Build**
- Manage tab with Pending, Urgent, All and the pending count. Skip MOB-14 and MOB-15 if D-01 is No.

**Verify**
- [ ] Hidden for ordinary members.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Visibility depends on server `isAdmin`.

## MOB-15: Admin actions (A02–A04)

**Depends on:** MOB-14 · **Report:** `reports/MOB-15.md`

**Build**
- Reason sheet for approve, reject, hide, restore, verify, delete, hide response. Broadcast confirmation.

**Verify**
- [ ] Deleting as admin notifies the owner with the reason.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** A 403 removes admin UI and reloads masters.

## MOB-16: Polish and accessibility

**Depends on:** MOB-13, MOB-15 · **Report:** `reports/MOB-16.md`

**Build**
- Small phone, tablet, large text, Gujarati and Hindi, screen reader labels.

**Verify**
- [ ] No overflow on any screen.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** Release build contains no mock switch.

## MOB-17: Joint test and release

**Depends on:** MOB-16 · **Report:** `reports/MOB-17.md`

**Build**
- Run `TEST-CASES.md` on Android and iOS with API-25.

**Verify**
- [ ] All blocking cases pass on both platforms.
- [ ] Text added in this chunk works in English and native, or the chunk adds no text.

**Security focus:** No open Critical, High or Medium finding.
