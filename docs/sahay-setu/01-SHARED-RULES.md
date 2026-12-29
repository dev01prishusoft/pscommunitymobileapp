# Sahay Setu: Shared Rules

> This file is identical in the API, Web and Mobile repositories. Change all three copies together.

## 1. What we are building

Sahay Setu (સહાય સેતુ / सहाय सेतु) is a help module inside the community platform. An active member posts a help request. Other active members of the **same Samaj** read it and respond. The Samaj admin manages masters and moderates content on the admin website, and can do quick moderation in the mobile app.

Module code in all three projects: `SAHAY_SETU`.

## 2. Scope

**In scope**
- Four-field request form: Category, Title, Description, Priority.
- Feed, search, filters, sorting, discussion with one level of replies.
- Lifecycle: Open, In Progress, Resolved, Closed, and reopen.
- Approval only for categories configured to need it (default: Financial Assistance).
- Admin moderation: approve, reject, hide, restore, delete with reason, hide or restore a response.
- Urgent verification followed by a one-time broadcast.
- In-app notifications, FCM push, member preferences, daily digest.
- Four masters: Help Category, Request Priority, Closure Reason, Notification Template.
- Admin dashboard, analytics and CSV export.
- Native language + English everywhere.

**Out of scope.** These appear in the original Word specification or the older prototypes and were dropped. Do not build them.
- Attachments of any kind.
- Content reporting by members (report reasons, report queue, `REPORTED` event).
- The Configuration screens: Module Settings, Audit Logs, Notification Log. Audit and delivery records are still **stored**.
- A separate Moderator role.
- Location or GPS, deadlines, automatic expiry, anonymous posting, private chat, payments, fundraising, cross-Samaj sharing, AI recommendations, machine translation of member content.

If sources disagree, this order wins: this file, then `02-API-CONTRACT.md`, then the mobile prototype, then the admin prototype, then the Word specification.

## 3. Delivery order across the three projects

| Phase | Work | Chunks | Starts after |
|---|---|---|---|
| 1 | Database: tables, seed data, master procedures | API-01 to API-06 | — |
| 2 | Master page integration: master API, then web master pages | API-07 to API-11, WEB-01 to WEB-06 | Phase 1 |
| 3 | API for mobile and web | API-12 to API-24 | Phase 2 API |
| 4 | Web implementation | WEB-07 to WEB-15 | Matching API chunk |
| 5 | Mobile implementation | MOB-01 to MOB-16 | MOB-01 to MOB-10 may start on mock data; integration needs Phase 3 |
| 6 | Joint end-to-end test and pilot | API-25, WEB-16, MOB-17 | All phases |

## 4. Native + English language design

### 4.1 Principle
Every piece of text belongs to exactly one of four groups.

| Group | Examples | Where it lives | How it is chosen |
|---|---|---|---|
| Master data | Category name, priority name, closure reason, template text | Base table holds the English text; one translation table per master holds every other language | Server picks by `Accept-Language` |
| Member names | Requester, responder | Existing `samaj.Member` columns `FirstName`/`LastName` and `FirstNameEnglish`/`LastNameEnglish` | Server picks by `Accept-Language` |
| Fixed UI text | Buttons, statuses, empty states, validation | Web i18n JSON; mobile locale JSON plus `LanguageResource` | Client picks by current language |
| Member content | Request title, description, responses, reasons typed by people | One `NVARCHAR` column | Shown exactly as typed |

Master data follows the translation-table pattern already used by Marital Status, Gender and Blood Group. Member names use the existing `samaj.Member` columns.

### 4.2 Rules
1. **Native** means the Samaj's own language, from `samaj.Samaj.DefaultLanguageId` → `lookup.Language`. Each Samaj has one native language.
2. The base column (`Name`, `Description`, `Title`, `Body`) always holds English. Each other active language has one row in the master's translation table.
3. `Accept-Language` starting with `en`, or missing, selects English. Any other value selects that language's translation.
4. If a translation is missing or blank, fall back to English. A user never sees an empty label.
5. A master form shows one text field per active language: English (required) plus each other active language (optional). If only English is active, it shows one field.
6. Business logic uses codes only (`URGENT`, `IN_PROGRESS`, `PREFERENCES`). Never compare display text.
7. Search matches the base text and every translation, whichever language is active.
8. All text columns are `NVARCHAR`. SQL literals use the `N'...'` prefix. Scripts are saved as UTF-8.
9. Length limits count UTF-16 code units, which is what SQL Server `LEN`/`NVARCHAR`, .NET `string.Length`, JavaScript `length` and Dart `length` measure.
10. Layouts allow native text to wrap and grow. No fixed-height containers around translated text.
11. Dates and relative times ("2 hours ago") are formatted on the client in the current language.
12. Notifications store the event code and parameters. The inbox renders them in the reader's current language. Push uses the language the member last used in Sahay Setu, falling back to the Samaj default.
13. Every chunk that shows text is verified in English and in the native language.

### 4.3 Fixed status labels (draft native text, to be proofread)

| Code | English | Gujarati | Hindi |
|---|---|---|---|
| `OPEN` | Open | ખુલ્લું | खुला |
| `IN_PROGRESS` | In Progress | પ્રગતિમાં | प्रगति पर |
| `RESOLVED` | Resolved | ઉકેલાયું | हल हो गया |
| `CLOSED` | Closed | બંધ | बंद |
| `PUBLISHED` | Published | પ્રકાશિત | प्रकाशित |
| `PENDING_APPROVAL` | Pending Approval | મંજૂરી બાકી | स्वीकृति लंबित |
| `HIDDEN` | Hidden | છુપાયેલું | छिपा हुआ |
| `REJECTED` | Rejected | નામંજૂર | अस्वीकृत |
| `DELETED` | Deleted | કાઢી નાખેલું | हटाया गया |

## 5. Roles

| Action | Member | Owner | Samaj admin |
|---|---|---|---|
| View published requests and respond | Yes | Yes | Yes, as a member on mobile |
| Edit, change status, delete own request | No | Yes | Status on web; admin delete |
| Edit or delete own response | Yes | Yes | As a member |
| See pending, rejected or hidden request | No | Own only | Yes |
| Approve, reject, hide, restore, delete any request | No | No | Yes |
| Verify urgency and broadcast | No | No | Yes |
| Masters, dashboard, analytics | No | No | Web only |

- Web admin: a `security.User` with role `Samaj` and a Samaj ID.
- Mobile admin: a member linked to an active, non-deleted `security.User` of the same Samaj that holds the `Samaj` role. The server checks this on every admin call.
- SuperAdmin turns the module on or off for each Samaj with the existing module screen (see section 5.1). SuperAdmin has no access to a Samaj's requests.

## 5.1 Enabling the module for a Samaj

Sahay Setu uses the same per-Samaj switch as Library, Advertisement and the other modules. No new screen is needed.

1. API-01 inserts `SAHAY_SETU` into `lookup.Module` as an active module. It does not enable it for any Samaj.
2. SuperAdmin opens Module Management, selects a Samaj, and switches Sahay Setu on or off. Optional Valid From and Valid To dates work as for other modules.
3. The module is available to a Samaj only when the module is active, the Samaj row is enabled, and today is inside the validity dates.
4. When it is off, the API returns 403 for every Sahay Setu call from that Samaj. The website hides the menu and masters, and the mobile app hides the tile.
5. Turning it off keeps all data. Turning it back on shows the same data.
6. The first time a Samaj uses the module, the API creates its default masters and templates in one transaction.

## 6. Field rules

| Field | Required | Limit | Rule |
|---|---|---|---|
| Category | Yes | — | Active category of the same Samaj. No default |
| Title | Yes | 150 | Trim. Plain text |
| Description | Yes | 5000 | Trim. Keep line breaks |
| Priority | Yes | — | Preselect the master marked default |
| Response | Yes | 2000 | Trim |
| Closure reason | No | — | Must apply to the chosen outcome |
| Closure explanation | Only if the reason requires it | 500 | Trim |
| Admin reason | Yes, for every admin action except broadcast | 500 | Broadcast uses a confirmation because verification already recorded a reason |
| Master code | Yes | 50 | `A-Z`, `0-9`, `_`. Fixed after creation |
| Master name | English: yes. Other languages: no | 200 | Unique per Samaj within each language |
| Master description (each language) | No | 500 | |
| Template title and body | English: yes. Other languages: no | 200 / 500 | Only `{title}`, `{member}`, `{reason}` |

## 7. Lifecycle and moderation

### 7.1 Status

| From | To | Discussion |
|---|---|---|
| `OPEN` | `IN_PROGRESS`, `RESOLVED`, `CLOSED` | Open |
| `IN_PROGRESS` | `RESOLVED`, `CLOSED` | Open |
| `RESOLVED` | `OPEN` | Read-only |
| `CLOSED` | `OPEN` | Read-only |

Status can change only while the request is `PUBLISHED`. Reopening clears the current closure fields; history stays in the audit table.

### 7.2 Moderation state

| State | Visible to | Owner can | Admin can |
|---|---|---|---|
| `PUBLISHED` | Whole Samaj | Edit (while active), change status, delete | Hide, change status (web), delete |
| `PENDING_APPROVAL` | Owner, admin | Edit, delete | Approve, reject, delete |
| `REJECTED` | Owner, admin | Read reason, delete | Delete |
| `HIDDEN` | Owner, admin | Read reason, delete | Restore to `PUBLISHED`, delete |
| `DELETED` | Admin on web. If an admin deleted it, the owner sees title, time and reason only | Nothing | Nothing |

- Creating in a category with `RequiresApproval` gives `PENDING_APPROVAL`. Everything else is `PUBLISHED`, including urgent requests.
- An owner edit that changes any field and lands in an approval category returns the request to `PENDING_APPROVAL`.
- A real edit increases `Revision` and clears urgent verification and broadcast.
- Saving with no change does nothing.
- An inactive master value already on a request may stay. A changed value must be active.
- Delete is always a soft delete. An admin can delete in any state except `DELETED`.

### 7.3 Discussion
- Allowed only on `PUBLISHED` requests that are `OPEN` or `IN_PROGRESS`.
- A reply's parent must be a visible top-level response on the same request.
- Authors edit and delete their own responses while discussion is open.
- A deleted or hidden response is returned to members without its text. Replies under it remain.
- `responseCount` counts only visible responses and replies.

### 7.4 Urgency
- Applies when the priority's push policy is `VERIFIED_BROADCAST` and the request is published and active.
- Verify records who, when and why. It sends nothing.
- Broadcast is a separate action, allowed once per revision.

## 8. Notifications

| Event | Recipients | Follows preferences |
|---|---|---|
| `NEW_REQUEST` | Other members, when policy is `PREFERENCES` and the request is first published | Yes |
| `NEW_RESPONSE` | Request owner | No |
| `NEW_REPLY` | Parent author, unless already notified as owner | No |
| `HIGH_REQUEST` | Admins, when `NotifyAdmin` and policy is not broadcast | No |
| `URGENT_REQUEST` | Admins, when `NotifyAdmin` and policy is broadcast | No |
| `URGENT_BROADCAST` | Other members after verification | Yes, and digest members get it at once |
| `RESOLVED`, `CLOSED`, `REOPENED` | Owner and participants | No |
| `PENDING_APPROVAL` | Admins | No |
| `APPROVED`, `REJECTED`, `HIDDEN` | Owner | No |
| `DELETED` | Owner, after an admin delete. Cannot be switched off | No |
| `DAILY_DIGEST` | Digest members, once a day, if there is at least one new request | Yes |

- The person who acted is never notified, except that an admin deleting their own request still records `DELETED`.
- One person gets at most one notification per action.
- Preferences: `RELEVANT` (default), `DAILY_DIGEST`, `OFF`. No selected categories means all. Preferences never change the feed.
- Admin recipients are members linked to an admin user. Admins without a linked member see the counts on the website.
- Push previews carry the title only, never the description. The deletion reason is shown in the app.
- Restoring a hidden request sends nothing.

## 9. Default master data

Seeding writes the English text to the base table and one translation row per active language. The Gujarati and Hindi text below is a draft; have a native speaker proofread it before seeding. For any other active language, seed the English text until a translation is provided.

### 9.1 Categories

| Code | English | Gujarati | Hindi | Approval |
|---|---|---|---|---|
| `MEDICAL` | Medical & Health | આરોગ્ય અને તબીબી | चिकित्सा और स्वास्थ्य | No |
| `JOBS` | Jobs & Career | નોકરી અને કારકિર્દી | नौकरी और करियर | No |
| `EDUCATION` | Education | શિક્ષણ | शिक्षा | No |
| `BUSINESS` | Business & Professional | વ્યવસાય અને પ્રોફેશનલ | व्यवसाय और पेशेवर | No |
| `ACCOMMODATION` | Accommodation | રહેઠાણ | आवास | No |
| `TRAVEL` | Travel & Transportation | મુસાફરી અને પરિવહન | यात्रा और परिवहन | No |
| `SOCIAL` | Social Support | સામાજિક સહાય | सामाजिक सहायता | No |
| `LEGAL` | Legal & Government | કાયદાકીય અને સરકારી | कानूनी और सरकारी | No |
| `LOST_FOUND` | Lost & Found | ખોવાયેલ અને મળેલ | खोया और पाया | No |
| `FINANCIAL` | Financial Assistance | આર્થિક સહાય | आर्थिक सहायता | Yes |
| `GENERAL` | General Help | સામાન્ય મદદ | सामान्य सहायता | No |

### 9.2 Priorities

| Code | English | Gujarati | Hindi | Level | Colour | Default | Notify admin | Push policy |
|---|---|---|---|---|---|---|---|---|
| `LOW` | Low | ઓછી | कम | 1 | `#63748B` | No | No | `NONE` |
| `NORMAL` | Normal | સામાન્ય | सामान्य | 2 | `#2563A6` | Yes | No | `PREFERENCES` |
| `HIGH` | High | વધુ | उच्च | 3 | `#B25F0B` | No | Yes | `PREFERENCES` |
| `URGENT` | Urgent | તાત્કાલિક | अत्यावश्यक | 4 | `#B4232C` | No | Yes | `VERIFIED_BROADCAST` |

Exactly one active default per Samaj. `VERIFIED_BROADCAST` always requires `NotifyAdmin` and admin verification.

### 9.3 Closure reasons

| Code | English | Applies to | Explanation required |
|---|---|---|---|
| `HELP_RECEIVED` | Help successfully received | `RESOLVED` | No |
| `INFO_RECEIVED` | Information received | `RESOLVED` | No |
| `SOLVED_OUTSIDE` | Found a solution outside the app | `RESOLVED` | No |
| `NOT_NEEDED` | Help no longer required | `CLOSED` | No |
| `MISTAKE` | Created by mistake | `CLOSED` | No |
| `DUPLICATE` | Duplicate request | `CLOSED` | No |
| `NO_RESPONSE` | No suitable response received | `CLOSED` | No |
| `OTHER` | Other | `BOTH` | Yes |

### 9.4 Templates (English)

| Event | Title | Body |
|---|---|---|
| `NEW_REQUEST` | New help request | {member} posted: {title} |
| `NEW_RESPONSE` | New response | {member} responded to {title} |
| `NEW_REPLY` | New reply | {member} replied in {title} |
| `HIGH_REQUEST` | High priority request | Review: {title} |
| `URGENT_REQUEST` | Urgent request | Verify: {title} |
| `URGENT_BROADCAST` | Urgent community request | {title} |
| `RESOLVED` | Request resolved | {title} was resolved |
| `CLOSED` | Request closed | {title} was closed |
| `REOPENED` | Request reopened | {title} is open again |
| `PENDING_APPROVAL` | Request pending approval | Review restricted request: {title} |
| `APPROVED` | Request approved | {title} was approved |
| `REJECTED` | Request rejected | {title} was rejected. Reason: {reason} |
| `HIDDEN` | Request hidden | {title} was hidden. Reason: {reason} |
| `DELETED` | Request deleted | Your request "{title}" was deleted by the Samaj admin. Reason: {reason} |
| `DAILY_DIGEST` | New help requests today | New help requests in your Samaj, including: {title} |

Admins edit templates but cannot add or delete them. `DELETED` must contain `{reason}` in English and in every translation.

## 10. Decisions to confirm before API-01

Each has a default, so work can continue unless the product owner objects.

| ID | Question | Default used in these docs |
|---|---|---|
| D-01 | Keep the mobile admin screens A01 to A04? | Yes. To drop them, skip API-21, MOB-14 and MOB-15 |
| D-02 | Keep hide and restore alongside admin delete? | Yes, both prototypes have them |
| D-03 | Master data storage | Translation tables, as for Marital Status and Gender |
| D-04 | Automatic escalation of unanswered requests? | Not built, because its settings screen is hidden. The dashboard lists unanswered requests |
| D-05 | Rate limits | 5 requests per member per day, 30 responses per hour, 3 broadcasts per Samaj per day |
| D-06 | Digest time | 19:00 IST |
| D-07 | Is a reason required for Approve? | Yes, as in both prototypes |
