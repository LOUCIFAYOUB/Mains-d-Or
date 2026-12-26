# Main d’Or backend delivery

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


The [final audit](FINAL_BACKEND_AUDIT.md) supersedes the initial verification totals below. The final audit passed 64 Flutter tests and a guarded Newman run of 16 public requests with 97 assertions. The [frontend plan](FRONTEND_INTEGRATION_PLAN.md), [Git allowlist](GIT_HANDOFF.md), and [database handoff](DATABASE_HANDOFF.md) govern integration of the audited code.

Flutter now has an integration for the supported marketplace reads and writes. The app sends authorized requests through the existing Supabase client. Checkout, workflow transitions, authorization and stock rules remain in PostgreSQL. The Flutter integration separates loading, errors, successful mutations and subsequent refresh results.

## Functional acceptance

| Feature | Implementation and local evidence | Live evidence | Frontend readiness and blocker |
|---|---|---|---|
| Auth and profile read | Existing signup, login, logout, restoration and role lookup preserved. Explicit refresh, recovery state and password update added | Login, logout, restoration and role lookup previously confirmed by project owner | Existing flows ready. Confirmation mail, recovery and password update require dedicated accounts and approved callback configuration |
| Catalogue | Existing typed model, filter, pagination and widget tests preserved | 16 public GET validations passed, including public product review read | Ready for browsing. Generic inactive-product RLS still needs isolated confirmation and policy review |
| Addresses | Own read, add, delete, selection and guarded edit, tested with HTTP fixtures | Pending | UI integration ready for scoped operations. Edit defaults off until effective grants are reviewed |
| Cart | Own persistent cart read, existing-cart RPC writes, totals, missing-cart and stock failures, tested locally | Pending | Existing-cart integration ready. First-use add depends on database initialization |
| Orders and checkout | Typed snapshots and states, read and checkout RPC, no duplicate in-flight submission, post-commit refresh | Pending | Ready for staging integration. Buyer cancellation needs an approved RPC. Validate multi-boutique grouping and stock in isolation |
| Artisan | Boutique request, approved-shop product creation, own reads, order actions, exact order count and low-stock page | Pending | Supported flows can be wired. Boutique and product edits, availability and stock flags default off pending reviewed grants. Full revenue and product deletion have no approved contract |
| Admin | Pending requests, approved decisions through RPC, scoped product and order supervision | Pending | UI integration available for dedicated admins. Moderation is undefined |
| Reviews | Public reads, delivered eligibility, rating checks, eligible insert and duplicate handling | Public GET passed | Reads and create integration available. Authenticated eligibility and insertion need isolated run. Edit and delete are blocked |
| Notifications | Own list, unread filtering and exact count. Guarded mark-read | Pending | Reads ready. Set the mark-read flag only after column grant verification |
| Storage | Typed integration interface and configurable local MIME/size validation | Pending configuration | Existing URLs continue to display. Upload, replacement and deletion need approved buckets, policies and URL update grants. Avatars and galleries lack a schema |

Authorized live validation covered public data only. Signed-in behavior, access isolation and writes still require dedicated test accounts and approved fixtures. Docker could not reach its engine and Supabase CLI was unavailable. The read-only exports contain no approved local schema migrations from which to start an equivalent disposable project. No live account or Storage writes, data mutations or migrations were executed.

## Verification results

| Check | Result |
|---|---|
| Dart formatting and Flutter analysis | Changed files formatted and no analyzer issues |
| Flutter test suite | 56 passed, including 23 new tests. HTTP requests use mocks |
| API artifact structure and snapshot checks | 30 method/path combinations, 112 Postman requests and 82 environment fields |
| Postman script harness | 420 synthetic response assertions across 112 requests, plus 112 wrong-status checks |
| Live public API run | 16 passed, 0 failed, 0 skipped, 105 assertions. [Sanitized report](../api/PUBLIC_API_TEST_REPORT.md) |
| Isolated auth, RLS, business-rule and write verification | Pending dedicated credentials and an approved test schema |

## File review for Git integration

All files are listed relative to the repository root. Review with the team before committing from the existing branch.

- New entry point under `app/lib/backend_test_main.dart`.
- Changed authentication files under `app/lib/data/service/auth_service.dart`, `app/lib/domain/model/auth_failure.dart`, `app/lib/presentation/auth/auth_cubit.dart`, and the temporary auth notice in `app/lib/main.dart`.
- New services under `app/lib/data/service/`: `address_service.dart`, `admin_service.dart`, `artisan_service.dart`, `cart_service.dart`, `marketplace_access.dart`, `notification_service.dart`, `order_service.dart`, and `review_service.dart`.
- New models under `app/lib/domain/model/`: `address.dart`, `cart.dart`, `database_values.dart`, `marketplace_failure.dart`, `marketplace_images.dart`, `marketplace_notification.dart`, `marketplace_order.dart`, and `review.dart`.
- New Cubits and states under `app/lib/presentation/marketplace/feature_cubits.dart` and `app/lib/presentation/marketplace/marketplace_cubit.dart`.
- New tests under `app/test/backend_test_screen_test.dart`, `app/test/marketplace_cubits_test.dart`, and `app/test/marketplace_services_test.dart`. Recovery extends `app/test/auth_cubit_test.dart`, `app/test/auth_service_test.dart`, and `app/test/support/fake_auth_service.dart`.
- New API runner and report under `docs/api/run-public-api.cmd`, `docs/api/run-public-api.cjs`, and `docs/api/PUBLIC_API_TEST_REPORT.md`. Review the updates to the collection, OpenAPI, endpoint reference, frontend integration, security coverage, database dependency report and API README.
- Review `docs/backend/BACKEND_PROGRESS.md` and this delivery report alongside the prior backend contract and endorsed metadata.

Production navigation and theme still belong to the frontend teammate. The only Phase 3 edit in the existing app entry file handles the new auth notice. Keep that enum branch if the temporary screen is kept, or carry the recovery state into the frontend's own callback flow. Review the previous uncommitted auth/catalogue files and API package separately. Leave root backups, IDE/build output, and any populated Postman environments out of the change. Do not export credentials from Postman.

## Next authorized work

1. Database teammate provides the approved schema or test project and distinct client, artisan and admin fixture accounts. Confirm first-cart initialization, generic active product visibility and sensitive column permissions first.
2. Run the guarded isolated collection against that project for ownership, checkout, stock changes, authorization, and review eligibility. Confirm Auth redirects and mail settings.
3. Frontend teammate wires the feature Cubits and retains the current-user scope of each provider. Enable individual grants-dependent controls only after confirmation. [Frontend integration](../api/frontend-integration.md)
4. Decide the scope of buyer cancellation, role conversion, image management and historical revenue before changing the contract. [Database dependencies](../api/database-dependencies.md)

## Résumé en français

L’intégration Flutter utilise les API existantes de Supabase pour le catalogue, les adresses, le panier, les commandes, les boutiques, l’administration, les avis et les notifications. Les services Dart préparent les requêtes et les Cubits gèrent le chargement, les erreurs et l’actualisation des écrans. Les règles sensibles, comme la séparation des commandes par boutique, la vérification des stocks et les autorisations, restent côté PostgreSQL.

La validation publique automatique a réussi pour 16 requêtes avec 105 assertions. Les écritures et les contrôles d’isolation des comptes sont testés localement avec des réponses simulées lorsque possible. Leur validation réelle nécessite un projet de test et des comptes dédiés. Les priorités côté base de données sont la création automatique du premier panier, la visibilité publique des produits actifs et les droits de modification par colonne. L’interface de test indépendante permet de vérifier les lectures sans modifier la navigation de production.

## Guest-mode follow-up

The backend preview opens the catalogue for a fresh install and keeps public data independent of profile loading. The existing service layer rejects protected guest operations before sending mutations. The navigation contract can return a local destination after verified authentication. A destination never executes a deferred write.

The routed frontend remains a separate integration. Its previously published patch is a historical baseline. Use the [guest-first router contract](FRONTEND_INTEGRATION_PLAN.md#guest-first-router-contract) for current behavior.
