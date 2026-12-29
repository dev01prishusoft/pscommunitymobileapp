# Sahay Setu Mobile: Acceptance Tests

All cases are blocking. Run them before release with two test Samaj, at least two members and one admin in the first.

| ID | Area | Steps | Expected | Result | Evidence |
|---|---|---|---|---|---|
| MOB-T01 | Access | Open the module in a Samaj where it is disabled | Not available | | |
| MOB-T02 | Access | Use a request ID from another Samaj | Treated as not found; nothing changes | | |
| MOB-T03 | Language | Switch between English and native | Labels, master names and member names switch | | |
| MOB-T04 | Language | Search using the other language's text | Record is found | | |
| MOB-T05 | Approval | Approve one pending request and reject another | Approved is public; rejected shows the reason to its owner only | | |
| MOB-T06 | Delete | Admin deletes a request whose owner has alerts Off | Owner receives the notification with the reason | | |
| MOB-T07 | Delete | Submit an admin action with a blank reason | Refused | | |
| MOB-T08 | Urgency | Verify, then broadcast twice | Verify sends nothing; broadcast is sent once | | |
| MOB-T09 | Moderation | Hide and restore a request | Disappears from and returns to the feed | | |
| MOB-T10 | Concurrency | Two sessions change the same request | Second is told it changed and sees fresh data | | |
| MOB-T11 | Safety | Enter HTML, script and SQL fragments as text | Stored and shown as plain text | | |
| MOB-T12 | Home | Receive 0, 3 and 12 notifications | No badge, 3, 9+ | | |
| MOB-T13 | Home | Collapse Quick Access behind More | Badge shows on More | | |
| MOB-T14 | Create | Post a normal request | Visible to other members at once | | |
| MOB-T15 | Create | Post in Financial Assistance | Pending; hidden from others | | |
| MOB-T16 | Create | Tap submit twice on a slow network | One request | | |
| MOB-T17 | Feed | Search, filter, sort, scroll pages | Correct results, no duplicates | | |
| MOB-T18 | Discussion | Respond, reply, edit, delete | Works; no second reply level | | |
| MOB-T19 | Lifecycle | Resolve, then reopen | Read-only, then open again | | |
| MOB-T20 | Delete | Another member opens the deleted request's link | Unavailable screen | | |
| MOB-T21 | Push | Tap a push in foreground, background, terminated | Correct screen opens | | |
| MOB-T22 | States | Go offline, then retry | Recovers without losing typed text | | |
| MOB-T23 | Session | Log out and log in as another member | No previous data | | |
| MOB-T24 | Admin | Log in as an ordinary member | No admin UI | | |
| MOB-T25 | Regression | Tap an existing notice push | Opens the notice screen | | |
| MOB-T26 | Access | SuperAdmin enables the module for Samaj A only, then disables it | Only Samaj A gains access; after disabling, access stops and data remains | | |
| MOB-T27 | Masters | Add a category with English only, then add Gujarati and Hindi | Each language shows its own text; missing translations show English | | |
