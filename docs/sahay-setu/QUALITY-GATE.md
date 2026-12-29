# Sahay Setu Mobile: Quality Gate

A chunk may be merged only when all six gates pass and the evidence is in `reports/<CHUNK-ID>.md`.

| Gate | Who | Pass condition |
|---|---|---|
| 1. Automated checks | Developer or CI | All commands succeed |
| 2. AI verification ×3 | Three different AI models | Each returns PASS on the final code |
| 3. Manual verification | Developer or tester | Every check in the chunk passes |
| 4. Security check | Developer, confirmed by reviewer | Every item PASS or justified N/A |
| 5. Code review | A developer other than the author | Approved |
| 6. Report | Author | Complete and committed |

## 1. Automated checks

```bash
dart format --set-exit-if-changed lib/features/sahay_setu test
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```
The debug APK build is required for integration and release chunks and optional for others.

## 2. Verification by three AI models

- Use three models from **different model families**, for example one each from Claude, GPT, Gemini or Grok. Three runs or three sizes of one model do not count.
- Run each in a fresh session. Do not show one model another's findings.
- Give each the same input: the diff, the full changed files, the chunk text and docs 01–03.
- Record the exact model name and version.
- If code changes after a review, rerun the affected reviews. Pure comment or doc edits do not need a rerun.
- Never send production data, secrets or real tokens.

| Severity | Meaning | Handling |
|---|---|---|
| Critical | Data leak across Samaj, auth bypass, data loss | Must fix |
| High | Broken main flow or exploitable weakness | Must fix |
| Medium | Wrong behaviour in a real edge case | Must fix |
| Low | Minor issue or style | Fix or note |

A finding may be rejected only with a written reason that the human reviewer accepts.

```text
Review this change for chunk <CHUNK-ID> of the Sahay Setu module in pscommunitymobileapp.
Read docs/sahay-setu/01-SHARED-RULES.md, 02-API-CONTRACT.md, 03-DESIGN.md and the chunk description.
Read the full changed files as well as the diff.
Check:
1. Does it do everything the chunk asks, and nothing out of scope?
2. Does it match the API contract exactly?
3. Bugs, edge cases, concurrency and error handling.
4. Security, using the checklist in docs/sahay-setu/QUALITY-GATE.md.
5. Native and English: hard-coded text, missing keys, wrong fallback, logic based on display text.
6. Do the tests fail if the behaviour breaks?
For each finding give severity, file:line, how to trigger it and a fix.
End with PASS or FAIL and list anything you could not verify.
```

## 3. Manual verification

Test in an Android device or emulator (and iOS from MOB-13). Use two test Samaj with clearly different names. Record the actual result and attach a screenshot, response or query output for each check. For mock-only chunks, mark server-dependent checks N/A with the chunk that will cover them.

## 4. Security checklist

- [ ] Routes are protected by `AuthGuard` and `ModuleGuard`.
- [ ] Actions and admin UI follow server-provided permissions.
- [ ] Push payload values are validated before use.
- [ ] State is cleared on logout and account switch.
- [ ] No content, tokens or personal data in logs, crash reports or local storage.
- [ ] Only the shared `ApiClient` is used, so auth, pinning and language interceptors apply.
- [ ] Retries cannot create duplicates.
- [ ] Malformed JSON and unknown codes do not crash the app.
- [ ] User text is not opened as a link or in a web view automatically.
- [ ] Mock data is unreachable in release.
- [ ] No new package without approval.

## 5. Human code review

- [ ] Scope matches the chunk
- [ ] Follows existing project patterns
- [ ] AI findings were handled properly
- [ ] Manual evidence is believable and matches the code
- [ ] Native translations read naturally
- [ ] Contract changes were shared with the other teams

## Rules for honest reports

- Write only results that were actually observed. Use `NOT RUN` with a reason otherwise.
- An AI assistant must not fill in the human review or sign-off.
- `NOT RUN` on a required gate blocks the merge.
