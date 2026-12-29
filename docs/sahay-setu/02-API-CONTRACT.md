# Sahay Setu: API Contract

> This file is identical in the API, Web and Mobile repositories. The API repository owns it. If an endpoint changes, update all three copies in the same delivery.

## 1. Conventions

- Base path: `/api/v1/SahaySetu` (controller `SahaySetuController`). Paths below are relative to it.
- Headers: `Authorization: Bearer <token>` and `Accept-Language: <code>` (`en`, `gu`, `hi`).
- JSON is camelCase. IDs are numbers. Enum values are upper-case codes.
- Timestamps are UTC in ISO 8601 with a trailing `Z`.
- `samajId` and `memberId` always come from the token. No request body or query accepts them.
- Writes to an existing request or response send `rowVersion` (base64 string). A stale value returns 409.
- Create calls send `clientRequestId` (GUID). Repeating the same GUID returns the first result and creates nothing new.

### Envelopes (existing `ApiResponse<T>` and `PagedResponse<T>`)

```json
{ "statusCode": 200, "succeeded": true, "message": "Request successful.", "data": {} }
```
```json
{ "statusCode": 200, "succeeded": true, "message": "...", "data": [],
  "pagination": { "currentPage": 1, "pageSize": 10, "totalCount": 0, "totalPages": 0,
                  "hasPreviousPage": false, "hasNextPage": false } }
```
```json
{ "statusCode": 400, "succeeded": false, "message": "...", "data": null,
  "errors": { "Title": ["Title is required."] }, "traceId": "..." }
```

`DELETE` calls carry `rowVersion` URL-encoded. List queries accept `page` (from 1), `pageSize` (default 10, max 100) and `search` (max 100 characters).

### Errors

| Status | Meaning | Client behaviour |
|---|---|---|
| 400 | Invalid input | Show field errors |
| 401 | No or expired token | Existing login handling |
| 403 | Not allowed, inactive member, module off | Show no-access state |
| 404 | Missing, other Samaj, or not visible | Show "unavailable" |
| 409 | Stale `rowVersion`, invalid transition, duplicate | Reload and tell the user |
| 429 | Rate limit reached | Show the message, keep the typed text |
| 500 | Server error | Generic message with retry |

## 2. Codes

| Name | Values |
|---|---|
| `status` | `OPEN`, `IN_PROGRESS`, `RESOLVED`, `CLOSED` |
| `moderationStatus` | `PUBLISHED`, `PENDING_APPROVAL`, `HIDDEN`, `REJECTED`, `DELETED` |
| `pushPolicy` | `NONE`, `PREFERENCES`, `VERIFIED_BROADCAST` |
| `applicableStatus` | `RESOLVED`, `CLOSED`, `BOTH` |
| `frequency` | `RELEVANT`, `DAILY_DIGEST`, `OFF` |
| `sort` | `LATEST`, `PRIORITY`, `OLDEST` |
| `tab` (mobile) | `ALL`, `MINE`, `RESPONDED` |
| `queue` (admin) | `ALL`, `URGENT`, `PENDING` |
| `responseState` | `VISIBLE`, `HIDDEN`, `DELETED` |
| moderation `action` | `APPROVE`, `REJECT`, `HIDE`, `RESTORE` |
| response `action` | `HIDE`, `RESTORE` |

## 3. Master endpoints (web admin, role `Samaj`)

`{master}` is `category`, `priority` or `closure-reason`.

| Method | Path | Purpose |
|---|---|---|
| GET | `/{master}/list` | Paged. Filters: `search`, `isActive` |
| GET | `/{master}/{id}` | One record |
| POST | `/{master}/upsert` | `id` 0 creates, otherwise updates |
| DELETE | `/{master}/{id}` | Only if never used, otherwise 409 |
| GET | `/{master}/dropdown` | Active records with localized `name` |

| Method | Path | Purpose |
|---|---|---|
| GET | `/template/list` | All templates |
| GET | `/template/{id}` | One template |
| POST | `/template/update` | Edit text and `isActive` |
| GET | `/language-info` | Active languages for master forms (see below) |

Common master fields:

```json
{ "id": 0, "code": "MEDICAL", "name": "Medical & Health", "description": null,
  "translations": [
    { "languageId": 11, "languageCode": "gu", "name": "આરોગ્ય અને તબીબી", "description": null },
    { "languageId": 12, "languageCode": "hi", "name": "चिकित्सा और स्वास्थ्य", "description": null } ],
  "sortOrder": 1, "isActive": true, "rowVersion": null }
```
- `name` and `description` are the English base values.
- `translations` holds one entry per active non-English language. On upsert, send the full list; an entry with a blank `name` removes that translation.
- List and get-by-id responses add `displayName` and `displayDescription` (localized by `Accept-Language`) and `isInUse`.

`GET /language-info` returns `{ "languages": [{ "languageId": 1, "languageCode": "en", "languageName": "English", "nativeName": "English", "isEnglish": true }] }`, listing active languages with English first. Master forms build one field per entry.

| Master | Extra fields |
|---|---|
| category | `iconName` (optional, max 50), `requiresApproval` |
| priority | `priorityLevel` (1–99, higher is more urgent), `colorHex` (`#RRGGBB`), `iconName`, `isDefault`, `notifyAdmin`, `pushPolicy` |
| closure-reason | `applicableStatus`, `requiresExplanation` |

Template: `{ id, eventCode, title, body, translations: [{ languageId, languageCode, title, body }], isActive, canDeactivate, rowVersion }`. `title` and `body` are English. Placeholder and `{reason}` rules apply to every language that is filled in.

Dropdown item: `{ id, code, name }` plus the master's extra fields.

## 4. Mobile member endpoints (role `SamajMember`)

| Method | Path | Input | Returns |
|---|---|---|---|
| GET | `/mobile/masters` | — | `Masters` |
| GET | `/mobile/requests` | `tab`, `search`, `categoryId`, `priorityId`, `status`, `sort`, paging | Paged `RequestCard` |
| POST | `/mobile/requests` | `clientRequestId`, `categoryId`, `priorityId`, `title`, `description` | `RequestDetail` |
| GET | `/mobile/requests/{id}` | — | `RequestDetail` |
| PUT | `/mobile/requests/{id}` | `categoryId`, `priorityId`, `title`, `description`, `rowVersion` | `RequestDetail` |
| DELETE | `/mobile/requests/{id}` | query `rowVersion` | Success |
| POST | `/mobile/requests/{id}/status` | `status`, `closureReasonId?`, `closureNote?`, `rowVersion` | `RequestDetail` |
| GET | `/mobile/requests/{id}/responses` | paging over top-level responses, oldest first | Paged `Response` with `replies` |
| POST | `/mobile/requests/{id}/responses` | `clientRequestId`, `body`, `parentResponseId?` | `Response` |
| PUT | `/mobile/responses/{id}` | `body`, `rowVersion` | `Response` |
| DELETE | `/mobile/responses/{id}` | query `rowVersion` | Success |
| GET | `/mobile/notifications` | paging | Paged `Notification` |
| GET | `/mobile/notifications/unread-count` | — | `{ count }` |
| POST | `/mobile/notifications/{id}/read` | — | `{ count }` remaining unread |
| POST | `/mobile/notifications/read-all` | — | `{ count: 0 }` |
| GET | `/mobile/preferences` | — | `{ frequency, categoryIds }` |
| PUT | `/mobile/preferences` | `frequency`, `categoryIds` | Same |

Tab contents: `ALL` is published requests. `MINE` is the caller's requests except deleted. `RESPONDED` is published requests where the caller has a visible response.

### Shapes

```json
// Masters
{ "isAdmin": false,
  "categories": [{ "id": 1, "code": "MEDICAL", "name": "Medical & Health", "iconName": null, "requiresApproval": false }],
  "priorities": [{ "id": 2, "code": "NORMAL", "name": "Normal", "priorityLevel": 2, "colorHex": "#2563A6", "isDefault": true }],
  "closureReasons": [{ "id": 8, "code": "OTHER", "name": "Other", "applicableStatus": "BOTH", "requiresExplanation": true }],
  "limits": { "titleMax": 150, "descriptionMax": 5000, "responseMax": 2000, "noteMax": 500 } }
```
```json
// RequestCard
{ "id": 101, "title": "...", "excerpt": "first 200 characters",
  "category": { "id": 1, "code": "MEDICAL", "name": "Medical & Health" },
  "priority": { "id": 2, "code": "NORMAL", "name": "Normal", "colorHex": "#2563A6" },
  "status": "OPEN", "moderationStatus": "PUBLISHED",
  "member": { "memberId": 55, "name": "...", "photoUrl": null },
  "isOwner": false, "responseCount": 3, "createdAt": "2026-12-29T06:30:00Z" }
```
```json
// RequestDetail = RequestCard without excerpt, plus:
{ "description": "...", "updatedAt": null, "rowVersion": "AAAAAAAAB9E=",
  "moderationReason": null,
  "closure": { "reasonName": null, "note": null, "closedAt": null },
  "urgency": { "isApplicable": false, "isVerified": false, "isBroadcast": false },
  "deletedInfo": null,
  "allowedActions": ["RESPOND", "REPLY", "EDIT", "DELETE", "MARK_IN_PROGRESS", "RESOLVE", "CLOSE", "REOPEN",
                     "APPROVE", "REJECT", "HIDE", "RESTORE", "VERIFY", "BROADCAST", "ADMIN_DELETE"] }
```
The list above shows every possible action. A real response contains only the ones allowed now. Clients render buttons from this list.

For an owner opening an admin-deleted request, only `id`, `title`, `moderationStatus: "DELETED"` and `deletedInfo: { reason, deletedAt }` are filled. Other fields are null and `allowedActions` is empty.

```json
// Response
{ "id": 900, "requestId": 101, "parentResponseId": null, "body": "...", "state": "VISIBLE",
  "member": { "memberId": 56, "name": "...", "photoUrl": null },
  "isOwner": true, "isEdited": false, "createdAt": "...", "rowVersion": "...",
  "allowedActions": ["REPLY", "EDIT", "DELETE", "ADMIN_HIDE", "ADMIN_RESTORE"], "replies": [] }
```
For members, a non-visible response has `body` and `member` set to null.

```json
// Notification
{ "id": 7, "eventCode": "NEW_RESPONSE", "requestId": 101, "title": "...", "body": "...",
  "isRead": false, "createdAt": "..." }
```
`requestId` is null for `DAILY_DIGEST`, which opens the feed. `PENDING_APPROVAL`, `HIGH_REQUEST` and `URGENT_REQUEST` open through `/mobile/admin/requests/{id}`. If mobile admin is dropped (D-01), these three events are not sent.

### FCM data payload (all values strings)
```json
{ "module": "SAHAY_SETU", "eventCode": "NEW_RESPONSE", "sahaySetuNotificationId": "7", "requestId": "101" }
```
This payload must not include `memberNotificationId`, which belongs to the existing notice inbox.

## 5. Admin endpoints

Web admin (role `Samaj`) calls `/admin/...`. Mobile admin (role `SamajMember` plus the server-side admin check) calls `/mobile/admin/...`. Both run the same service.

| Method | Path after `/admin` or `/mobile/admin` | Input | Returns | Mobile |
|---|---|---|---|---|
| GET | `/counts` | — | `{ pending, urgent }` | Yes |
| GET | `/requests` | `queue`, `search`, `categoryId`, `priorityId`, `status`, `moderationStatus`, `sort`, paging | Paged `AdminRequestCard` | Yes |
| GET | `/requests/{id}` | — | `AdminRequestDetail` | Yes |
| GET | `/requests/{id}/responses` | paging | Paged `Response` | Yes |
| POST | `/requests/{id}/moderate` | `action`, `reason`, `rowVersion` | `AdminRequestDetail` | Yes |
| POST | `/requests/{id}/delete` | `reason`, `rowVersion` | Success | Yes |
| POST | `/requests/{id}/verify` | `reason`, `rowVersion` | `AdminRequestDetail` | Yes |
| POST | `/requests/{id}/broadcast` | `rowVersion` | `{ recipientCount }` | Yes |
| POST | `/responses/{id}/moderate` | `action`, `reason`, `rowVersion` | `Response` | Yes |
| POST | `/requests/{id}/status` | `status`, `closureReasonId?`, `closureNote?`, `reason`, `rowVersion` | `AdminRequestDetail` | No |
| GET | `/responses` | `search`, `state`, `requestId?`, paging | Paged `Response` + `requestTitle` | No |
| GET | `/dashboard` | `fromDate?`, `toDate?`, `categoryId?` | `Dashboard` | No |
| GET | `/dashboard/export` | same filters | `text/csv` file | No |

- Queue `URGENT`: published, active requests whose priority uses `VERIFIED_BROADCAST`. `counts.urgent` counts those not yet broadcast.
- Queue `PENDING`: `PENDING_APPROVAL`.
- Queue `ALL` includes deleted requests on web and excludes them on mobile.
- `allowedActions` on admin routes contains only admin actions. On web it can also contain the status actions.
- `AdminRequestCard` adds `rowVersion`, `isVerified`, `isBroadcast`, `deleteReason`, `deletedByAdmin`.
- `AdminRequestDetail` adds `urgency.verifiedBy`, `verifiedAt`, `verificationNote`, `broadcastAt`, and fills `deletedInfo` for any deleted request.
- Admin responses include the text of hidden responses. Text of responses deleted by their author is withheld.

```json
// Dashboard
{ "published": 0, "open": 0, "inProgress": 0, "resolved": 0, "closed": 0,
  "pendingApproval": 0, "deletedByAdmin": 0, "unanswered": 0, "resolutionRate": 0,
  "byCategory": [{ "categoryId": 1, "name": "...", "count": 0 }],
  "byClosureReason": [{ "name": "...", "count": 0 }],
  "unansweredRequests": [{ "id": 1, "title": "...", "createdAt": "..." }] }
```
- Status counts cover published requests only.
- `resolutionRate` = resolved ÷ published × 100, rounded, 0 when nothing is published.
- `unanswered` = published active requests with no visible response. The list holds the 10 oldest.
- Date filters apply to `createdAt`, inclusive, in IST.
- The CSV holds aggregate numbers only: UTF-8 with BOM, localized labels, and formula characters escaped.
