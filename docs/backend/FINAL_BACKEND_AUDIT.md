# Final backend audit and integration readiness

The backend is ready for coordinated frontend integration and public catalogue use. The release gate for private reads, writes and stock-sensitive workflows remains an authorized isolated Supabase run, followed by resolution of the release-critical database findings.

## Problems corrected

| Finding | Correction and evidence |
|---|---|
| Private Cubit state depended on the provider being recreated after account change | Account-scoped Cubits take the shared AuthCubit, clear private state on logout/account switch, and discard late read/write completions. An unauthenticated or forbidden response also clears previous state. Regression tests cover switch, logout, and disposal. |
| Separate cart and checkout controls could submit concurrent changes | Checkout reserves the shared CartCubit while it submits and reconciles. Concurrent cart edits fail safely and duplicate checkout submissions are ignored. A server write already sent still requires read reconciliation after a network failure or session change. |
| Profile parsing accepted any returned row with a recognized role | ProfileService verifies the returned ID equals the current account. Unknown or null roles remain unprivileged. Tests cover empty, mismatched and malformed rows. |
| Product price parsing duplicated the marketplace numeric parser | Product, cart and order models now share finite numeric parsing for amounts. Server-saved prices remain authoritative. |
| The standalone entry imported the temporary main.dart widget, which would collide with production routing | The auth test UI now lives in its own module. The backend entry point imports that module directly. Current temporary main and tests reuse it. |
| Verification was thin around staff reads, product creation and nullable notification and review fields | New mocked HTTP tests check approved shop preconditions, pending boutique creation, admin read scope and cursors, nullable fields and invalid response handling. |

## Final checks

| Check | Result |
|---|---|
| Flutter analysis | Zero issues |
| Flutter tests | 64 passed, eight added in this audit |
| Flutter line coverage | 72.9% of instrumented lines overall, 78.1% excluding temporary interfaces and entry files. [Per-file report](FLUTTER_COVERAGE.md) |
| Standalone backend web compilation | Passed with `flutter build web --no-pub --debug --target lib/backend_test_main.dart --output build/backend-audit-web` |
| API artifacts | 30 HTTP method/path combinations, 112 Postman requests, 82 environment fields. Metadata and reference validation passed |
| Offline Postman harness | 420 response assertions and 112 unexpected-status checks |
| Newman public | 16 passed, 0 failed, 0 skipped, 97 assertions. [Sanitized report](../api/NEWMAN_PUBLIC_TEST_REPORT.md) |
| Contract comparison | Identical exports reported zero changes. A synthetic product nullability change identified the product service and affected request variants |
| Isolated authenticated and mutation workflows | Pending approved schema or test project and dedicated fixtures |

Newman ran the collection's public assertions. The compatible public runner also checks that a discovered fixture is returned by selected filters, explaining its different assertion count. Newman and npm were installed in the ignored build directory. WSL reports Ubuntu under WSL 2. Docker's Linux engine pipe is missing even outside the sandbox, Supabase CLI is unavailable, and the repository contains CSV exports rather than approved local migrations. The audit used public GET requests and kept isolated mutations gated.

## Security and module review

| Module | Implementation and evidence | Release dependency |
|---|---|---|
| Auth and profiles | Service sends only approved registration metadata, handles SDK sessions/recovery, verifies profile identity and clears old role state. Local auth and parsing tests passed | Mail, callback and password recovery must be exercised with synthetic accounts. Profile edits and artisan role conversion need approved contracts |
| Catalogue | Guest reads, active and approved filters, literal search, price/category/city matching, pagination and details implemented and public-live validated | Generic inactive-product visibility under RLS requires an audit fixture and database confirmation |
| Addresses | Own reads, create, select and delete implemented. Edit is gated and mocked | Confirm UPDATE column grants and isolated own/foreign tests |
| Cart | Own reads and display-only totals. Add, quantity and remove call existing RPCs. Missing-cart and stock errors tested locally | Fix first-cart initialization, reconcile legacy direct-write grants and validate concurrent mutations |
| Checkout and orders | Checkout sends only the address ID. Order history and details use saved prices and delivery snapshots. Staff transitions use the status RPC | Confirm order splitting, stock decrement/restoration, cross-user isolation and cancellation rules. Buyer cancellation remains blocked |
| Artisan | Own boutique, submit pending request, approved-own product creation, reads and order actions | Verify sensitive column permissions. Stock and availability controls stay gated, and deletion and authoritative revenue await approved contracts |
| Administration | Staff profile guard, pending and supervision reads, approve/refuse RPCs | Verify effective administrator permissions against a dedicated account. No moderation write surface is approved |
| Reviews | Public reads validated. Authenticated eligibility, rating and duplicate handling tested locally | Validate write policy live. Edit/delete require policies |
| Notifications | Own reads and exact unread count. Mark-read is limited to its field and disabled by default pending grants | Verify ownership and effective `est_lue` update permission |
| Storage | Existing URLs plus interface and size/MIME validation tested locally | Provide approved buckets and path policies. Avatar and multi-image contracts remain undefined |

Static checks of tracked and backend candidate text found no literal secret key, JWT, or private key header. The existing publishable key is confined to the app config in that scan. Temporary Postman workspace and environment YAML remain manual-review inputs. Logs and UI use typed safe messages. Tests verify request shape and local behavior. Supabase RLS, real permission combinations, and transaction effects remain outside the proof provided by mocks.

## Team handoff

- [Frontend integration plan](FRONTEND_INTEGRATION_PLAN.md) records the router, auth and dependency differences at the actual frontend tip.
- [Git handoff](GIT_HANDOFF.md) gives the staging allowlist and proposed commit message.
- [Database handoff](DATABASE_HANDOFF.md) separates confirmed snapshot findings from unverified deployed behavior and documents the next export comparison.
- [Delivery](BACKEND_DELIVERY.md) and [progress](BACKEND_PROGRESS.md) record implementation and live acceptance boundaries.

In plain terms, the app now clears the previous person's marketplace data when accounts change and keeps two checkout controls from racing in one cart. The tests show that the Flutter code sends the right requests and handles failures safely. An isolated database run is still needed to prove what happens to real rows when permissions, inventory changes, and order transactions interact.

## Résumé en français

L’audit a corrigé la conservation de données après un changement de compte, les envois concurrents du panier et la dépendance de l’interface de test au fichier principal. Les 64 tests Flutter et les 16 requêtes publiques Newman ont réussi. L’intégration avec le frontend peut commencer. La mise en production des écritures sensibles exige encore un environnement Supabase isolé, des comptes de test et la validation des politiques de la base.
