# Sahay Setu Mobile: Design

Open `prototype/sahay-setu-mobile.html` in a browser. Screen IDs (S01–S19, A01–A04) in these docs refer to it.

## 1. Existing code to follow

| Need | Reference |
|---|---|
| Feature structure | `lib/features/library/`, `lib/features/notice_board/` |
| Reading `pagination` from `PagedResponse` | `lib/features/library/repositories/library_repository_impl.dart` |
| Paged lists | `PaginationMixin` as used in `lib/features/samaj/controllers/samaj_sanstha_controller.dart` |
| Routes and guards | `lib/core/constants/app_router.dart` (`AuthGuard()`, `ModuleGuard(AppModule.library)`) |
| Registration | `lib/core/constants/di.dart` |
| Module code | `lib/core/module_permission/models/app_module.dart` |
| Home tile | `MenuItem` in `lib/features/home/controllers/home_controller.dart`; `_buildQuickAccessGrid` in `lib/features/home/pages/home_page.dart` |
| Push | `lib/core/services/push_notification_service.dart` |
| Logout cleanup | `lib/core/auth/auth_state.dart` |

## 2. Files to add

```text
lib/features/sahay_setu/
  models/         sahay_setu_enums.dart, sahay_setu_masters.dart, help_request.dart,
                  help_response.dart, sahay_setu_notification.dart, sahay_setu_preference.dart
  repositories/   sahay_setu_repository.dart (interface), sahay_setu_repository_impl.dart,
                  sahay_setu_mock_repository.dart
  controllers/    sahay_setu_badge_controller.dart, sahay_setu_feed_controller.dart,
                  help_request_form_controller.dart, help_request_detail_controller.dart,
                  sahay_setu_notification_controller.dart, sahay_setu_preference_controller.dart,
                  sahay_setu_admin_controller.dart
  pages/          sahay_setu_feed_page.dart, help_request_form_page.dart, help_request_detail_page.dart,
                  sahay_setu_notifications_page.dart, sahay_setu_preferences_page.dart
  widgets/        cards, badges, sheets, skeleton
test/features/sahay_setu/
```
Empty `controllers` and `pages` folders may already exist locally. The repository has no `test/` folder yet, although CI runs `flutter test`.

## 3. Routes

| Constant | Path | Arguments |
|---|---|---|
| `sahaySetu` | `/sahay-setu` | optional `tab` |
| `sahaySetuForm` | `/sahay-setu/form` | optional `requestId` |
| `sahaySetuDetail` | `/sahay-setu/detail` | `requestId`, `asAdmin` |
| `sahaySetuNotifications` | `/sahay-setu/notifications` | — |
| `sahaySetuPreferences` | `/sahay-setu/preferences` | — |

All use `middlewares: [AuthGuard(), ModuleGuard(AppModule.sahaySetu)]`.

## 4. Language
- Add keys to `LK` in `lib/core/localization/translation_keys.dart` with the prefix `sahay_setu_`.
- Add the same keys to `assets/locales/en_US.json` and `assets/locales/gu_IN.json`.
- `LocalizationService` also downloads `LanguageResource` rows from the server. Keep a running list in `docs/sahay-setu/strings.csv` (`key,en,gu,hi`) so the API team can seed them in API-24. Hindi reaches the app only this way, because there is no bundled Hindi file.
- Use `.tr` and `.trParams` for every fixed string.
- `LanguageInterceptor` already sends `Accept-Language`. Listen to `LocalizationService.currentLocale` with `ever(...)` and reload masters and visible data when it changes. Dispose the worker in `onClose`.
- Unknown enum codes parse to `unknown` and never throw.

## 5. Things in the existing app that need care

| Existing behaviour | What to do |
|---|---|
| `ApiClient.getPaginated` ignores the top-level `pagination` object | Parse it in the repository, as the library repository does |
| `RetryInterceptor` retries timed-out calls, including POST | Generate one `clientRequestId` per draft and reuse it on retry |
| `DELETE` carries `rowVersion` in the query | URL-encode it, because base64 can contain `+`, `/` and `=` |
| There is no failure type for 409 or 429 | Check how `network_exception_mapper.dart` reports them and map both in the repository to feature-specific failures |
| Every push tap opens `NoticeChannelPage` | Branch on `data['module'] == 'SAHAY_SETU'` at the start of `_handleMessageTap` |
| `TokenManager.isSamajAdmin` is broader than the server rule | Show admin UI only when `/mobile/masters` returns `isAdmin: true` |
| Controllers registered with `fenix: true` can outlive a session | Clear Sahay Setu state on logout |

## 6. UI rules
- Use the app theme. `#042563` is only the default primary colour. Badge green is `#1E8E3E`.
- Reuse `AppCard`, `AppPrimaryButton`, `AppFormTextField`, `AppEmptyState`, `AppErrorState`, `MemberAvatar`, `PSDelightToastBar`, `Debouncer`.
- Buttons come from `allowedActions`. Do not re-implement permission rules in widgets.
- Tapping a member opens `AppRouter.memberProfile` with `{'memberId': id}`.
- Parse `colorHex` defensively and fall back to grey.
- Count characters with `text.length` to match the server. Flutter's `maxLength` counts visible characters, which undercounts Gujarati.
- Touch targets at least 48 px, semantic labels on icons, and layouts that survive 1.3× text scale.
- Keep request content in memory only. Do not write it to disk, logs or `CrashReporter`.
- Mock data is for development. A release build must use the real repository.
