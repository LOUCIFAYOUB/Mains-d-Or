# Backend implementation progress

## Current review, 26 December 2026

The earlier delivery on GitHub includes Supabase Auth, profile lookup, catalogue, cart RPCs, orders, addresses, notifications, reviews, staff services and API automation. Guest startup, one-shot protected navigation, conditional edit adapters and initial checkout refresh logic were already present locally. Older milestones below are historical.

This delta represents a missing cart without a synthetic ID, keeps first add on the existing RPC, blocks uncertain checkout until explicit reconciliation, clears role-scoped data, prepares confirmed conversion with a refreshed profile and integrates private image signing with fallback and simulated writes. Edit tests cover owner filters, price, stock and activation. See [integration contract](FRONTEND_INTEGRATION_PLAN.md), [database gates](DATABASE_HANDOFF.md) and [exact delivery list](GIT_HANDOFF.md).

| Check | Evidence |
|---|---|
| Compilation | Flutter analysis clean in both workspaces. Backend web release compilation passed |
| Backend | 83 Flutter tests passed including guest, session, first-add, conversion, editing, image and checkout recovery fixtures |
| Isolated frontend | 87 tests passed including four router and form integration tests using the existing guest overlay for frontend f9f1850. The production branch still has a placeholder home and login-first router |
| API artifacts | 30 documented method/path pairs, 112 Postman requests, 82 environment entries. Offline harness passed 420 assertions and 112 unexpected-status checks |
| Live checks | DNS resolution failed before Newman discovery and public metadata access. Zero requests verified this run. The earlier Newman result of 16 passes and separate guest runner result of nine passes and seven skips are historical |
| Publication | Published baseline f24068a. Current 38-path delta is local and unstaged |

Local fixtures establish client behavior only. They cannot establish database enforcement, remote first-add behavior or anonymous signing. No business writes, Auth account creation, Storage changes or schema changes were performed. The reported conversion and private Storage contracts remain secondary information. The revised PDF was unavailable. See the December gates before enabling any conditional operation.


- [x] A. Audited main, working-tree changes, existing Flutter and API artifacts, and the November database snapshot. No newer approved grants or migrations were found. Python and Flutter are available. VS Code bundles a Node runtime. Newman and Supabase CLI are absent from PATH. Docker cannot reach its engine.
- [x] B. Discovered public fixtures automatically. The one-command collection run passed 16 GET requests with 105 assertions.
- [x] C. Added session refresh and recovery password integration, preserving catalogue behavior.
- [x] D. Added addresses and existing-cart integration. Address edits require a verified grant.
- [x] E. Added checkout, history, order details and snapshots.
- [x] F. Added approved artisan and admin operations. Sensitive edits require verified grants.
- [x] G. Added reviews and notifications, and a Storage interface with configured file validation.
- [x] H. Flutter analyze passed, all 56 Flutter tests passed, and 420 assertions across 112 Postman requests ran in the synthetic harness.
- [x] I. Updated API and frontend handoff with database dependencies.
- [x] J. Recorded results, file inventory and pending integration in [Backend delivery](BACKEND_DELIVERY.md).

Pending external work includes dedicated account access, isolated live mutation and RLS tests, recovery redirect configuration and the approved database changes in [Database dependencies](../api/database-dependencies.md).

Direct live writes, role credentials, database migrations and production UI are outside this execution scope. Conditional edits require verified column grants.

## Final audit

- [x] Checked both remote branch tips, reviewed shared-file conflicts and detached the backend smoke app from production navigation.
- [x] Scoped private feature state to account changes, serialized cart edits during checkout and added profile and staff regression tests.
- [x] Passed 64 Flutter tests with 72.9% instrumented line coverage and passed the Newman public suite.
- [x] Documented integration gates and tested the repeatable metadata comparison.
- [ ] Run authorized isolated role, RLS, checkout and inventory tests when the database teammate supplies an approved schema or test project. [Final audit](FINAL_BACKEND_AUDIT.md)

## Delivery preparation 28 November 2026

- [x] Fetched remote references and confirmed that main and frontend tips match the preceding audit. No newer database migration or export was available.
- [x] Verified the 85-file backend delivery allowlist and blank credential template. [Git handoff](GIT_HANDOFF.md)
- [x] Adapted the frontend auth forms and router in an isolated archive. The combined analyzer and 67 tests passed.
- [x] Compiled both isolated web entry points and checked the ten-file patch against the fetched frontend tip.
- [x] Mapped available and future frontend screens to the implemented backend contracts. [Screen mapping](SCREEN_BACKEND_MAPPING.md)
- [ ] Obtain approval for staging, committing, pushing and merging as separate Git operations.

## Guest-first requirement

- [x] Opened the public catalogue on launch in the backend preview using a session-independent read client.
- [x] Added typed protected destinations, account-aware one-shot resume and expiry. Guest writes still fail before reaching Supabase.
- [x] Flutter analysis passed in both workspaces. The backend passed 73 tests and the isolated frontend integration passed 12 targeted tests, including protected checkout navigation and logout to public home.
- [x] Updated the API contract and public read-only runner to discover approved boutiques even when no public products are visible.
- [ ] Obtain the approved `devenir_artisan()` definition, grants and preconditions, and verify public/private Storage fixture policies.
- [ ] Integrate the verified guest route contract into the frontend branch after team approval.
