# Security and API coverage

**Hosted release, 31 December 2026.** Follow the [current contract and integration guide](hosted.md) for session gates, RPCs, private media and live test coverage. Older availability notes below describe earlier snapshots.


## December 2026 contract status

This update supersedes older provisioning assumptions below. The revised PDF was unavailable. The teammate reports first-add cart creation with unchanged RPCs, immediate single-role client conversion via `devenir_artisan()` with an empty cart and no active orders, retained history and separate admin boutique approval. Confirm the definition, response, execution grants, history access and business checks before enabling conversion. No new operation was added to the executable collection.

The reported private buckets are `images-produits` and `images-boutiques`. Store relative paths, sign for display and validate JPEG, PNG or WebP up to 5,242,880 bytes. Confirm anonymous signing on an approved fixture, owner paths, binding permissions and cleanup before enabling writes. Address, boutique, product, price, stock, activation and notification updates remain conditional on effective grants. Verify inactive-product RLS, profile UPDATE and sensitive columns separately. Client cancellation, review and product deletion remain unsupported.


## Authorization matrix

Permissions below describe the approved application contract. Exported policies and grants still need negative tests using distinct user JWTs in an isolated project. In particular, column grants were absent from the export.

| Resource or action | Guest | Client | Artisan | Admin |
|---|---|---|---|---|
| Categories, catalogue | Read | Public read | Public read, plus own product data through artisan queries | Public read, plus allowed supervision |
| Boutiques | Approved only | Approved only | Own status and approved public records. Submit one pending boutique | Read pending and all permitted boutiques. Approve or refuse via RPC |
| Profiles | — | Own read | Own read | Own read. Broader user management is undefined |
| Addresses | — | Own read, insert and delete. PATCH requires grant review | No app operation | No app operation |
| Cart | — | Own read. Add, set and remove through RPC | — | — |
| Orders and order items | — | Own read and checkout | Own boutique orders and allowed transitions | Allowed read and status transitions |
| Products | Active in approved boutiques through catalogue queries | Catalogue read | Own products, insert under approved boutique. PATCH requires grant review | Read allowed for supervision. Moderation requires an approved contract |
| Reviews | Public read | Read, insert after delivered purchase. One per product | Public read | Public read |
| Notifications | — | Own read and unread. Mark-read requires column grant review | Same own policy | Same own policy |
| Storage | Existing image URLs subject to their host | Same read | Upload and management pending buckets, path rules and policies | Moderation undefined |
| Auth | Signup, login, recovery initiation | Own session, refresh and logout | Own session, refresh and logout | Own session, refresh and logout |

An admin in this matrix is an ordinary authenticated user with the application role `admin` in `profile`. Use a dedicated admin JWT for admin requests. The app never needs service-role access.

## Coverage matrix

| Module | Flutter today | API surface available in the snapshot | Pending or conditional |
|---|---|---|---|
| Auth | `AuthService` and `AuthCubit` cover signup, login, logout, session restoration and monitoring. Reset email requires a configured redirect | Supabase Auth signup, password and refresh grants, session lookup, logout and recovery | Email configuration, installed recovery handler and password change screen. Artisan conversion and role management need business and database approval |
| Profiles | `ProfileService`, typed `Profile` and roles | Own profile read | Profile update, avatar, role edits |
| Catalogue | `ProductService`, `BoutiqueService`, `CategoryService`, catalogue Cubits | Public reads, details, case-insensitive searches, filters, ID cursor and server sorting | Flutter exposes ID sorting. Price sorting exists in the HTTP examples. Generic anonymous product REST visibility relies on an RLS fix |
| Addresses | `AddressService`, `AddressCubit` | Own read, insertion, deletion and ownership check | Verify UPDATE column grants for PATCH |
| Cart | `CartService`, `CartCubit` | Own cart/line reads, first-add RPC and existing-cart operations. Server validates stock. Client can compute display totals | Verify reported initialization in the add RPC. Missing embedded product means unavailable |
| Orders | `OrderService`, history/detail/checkout Cubits | Checkout, own history, order/line detail and status. Artisan/admin transition RPC | Buyer cancellation and isolated confirmation of stock, snapshots and transitions |
| Artisan | `ArtisanService`, boutique/product/dashboard Cubits | Own boutique and products, pending boutique request, product insert under approved boutique, received orders, allowed status changes, low-stock listing and scoped order count | Confirm descriptive boutique and product write grants. Define deactivation, deletion and period-based revenue |
| Admin | `AdminService`, `AdminBoutiquesCubit`, admin order Cubits | Read authorized shops, products and orders. Approve/refuse and allowed status transitions | Define moderation if required. No boutique suspension contract |
| Reviews | `ReviewService`, `ReviewCubit` | Public product reviews, delivered-purchase eligibility RPC, unique eligible insert | Editing and deletion policies |
| Notifications | `NotificationService`, `NotificationCubit` | Own read, unread list and exact unread count | Verify UPDATE on `est_lue` and restriction of other columns. Push delivery is outside the snapshot |
| Storage | ImageService signs relative paths with a session-free client | Existing URL fields on product and boutique rows | Buckets, owner policies, path rules, limit configuration, replacement and deletion lifecycle. Avatar and multiple image support need schema work |

## Security findings from the metadata

| Finding | Effect | Owner action |
|---|---|---|
| Anonymous product SELECT policy checks boutique approval and omits `actif` | Inactive rows in approved shops may be reachable through generic anonymous Data API calls. Catalogue services add the flag to their queries | Database teammate adds a public `actif` predicate and retains separate intentional owner/admin read policies |
| Boutique UPDATE has table-level grant and an owner policy whose new-row check is ownership | Status and owner column protection needs direct verification. Allowlisting fields in Flutter alone cannot enforce moderation | Database teammate limits UPDATE to approved editable columns and tests self-approval denial |
| Address, product and notification UPDATE policies are present while exported table UPDATE grants are absent | Column grants may exist, but cannot be inferred. Positive writes are conditional | Database teammate supplies effective column grants or an approved narrow RPC |
| Cart tables have legacy write policies and some direct table grants | Direct cart writes can diverge from the documented RPC-only contract where grants allow | Database teammate removes conflicting direct paths after cart initialization works |
| Access to trigger functions and TRUNCATE/TRIGGER grants appears in the export | RLS only governs covered row operations. API routing and privileges need a dedicated review | Database teammate audits effective and default grants, restricts function execution, and verifies intended RPC grants |
| Profile role allows NULL and has a quoted-literal default in the snapshot | Direct or legacy insertion can produce unexpected values even though the signup trigger supplies `client` | Database teammate audits existing rows and repairs defaults/constraints. Flutter keeps unknown roles unprivileged |
| Admin functions use database role checks | Client or artisan tokens must fail approval, and only admin or the owning artisan may change an order’s status | Database teammate verifies security definer ownership, search path, exact EXECUTE grants and status checks |

## Isolated live acceptance

Use a disposable project containing separate client A, client B, artisan and admin accounts. Seed active and inactive products in approved shops, a hidden boutique, client-specific carts and lines, addresses, orders and notifications, and delivered and undelivered purchases. The same item must be proven to exist for the owner before accepting an empty response for another user. Use distinct fixtures for successful approval, refusal and self-approval denial.

| Scenario | Evidence required |
|---|---|
| Anonymous visibility | Confirm an inactive fixture exists in an approved shop as its owner/admin. Generic guest lookup should become empty after the policy fix. Repeat for a known unapproved shop |
| Ownership isolation | Run the owner controls and second-user empty checks for address, cart, lines, order, order items, profile and notifications |
| Role and sensitive columns | Use a disposable client for denied role, approval, order status and stock mutations. Test an owning artisan’s pending shop against self-approval. Read the same fixture afterward to verify that its sensitive values did not change |
| Cart | Verify existing-cart add, set, remove and persistence. Verify invalid and overstock quantities are rejected and do not change lines. Re-run first-use add after the initialization fix |
| Checkout | Start with products from at least two boutiques and a known address. Verify one new order per boutique, total and line snapshots, expected stock deltas, and cart lines cleared. Verify a separate cross-owner address rejection leaves orders and stock unchanged |
| Order transitions | Check authorized legal transitions, a rejected illegal jump, and cancellation stock restoration exactly once. Use a disposable order for each mutating case |
| Reviews | Test delivered eligibility, ineligible insertion denial and duplicate constraint failure. Confirm only the original row remains |
| Notifications | Verify own unread result and mark-read after effective grants are confirmed. The other user’s notification must remain invisible and unchanged |
| Auth | Validate sign-in, refresh rotation, logout, email confirmation, recovery link and password update with test mail. Provide a wrong credential once, then observe intended Auth error |
| Storage | After buckets are provisioned, test public reads, own uploads and replacements, foreign-object write denial, disallowed MIME and size, and cleanup in an isolated bucket |

Prior live evidence supplied by the project owner covers authentication smoke flows and catalogue testing. The automated public run exercised 16 GET requests, including product reviews. The authenticated, security and mutation requests in this table still require isolated live execution. [Public API run](PUBLIC_API_TEST_REPORT.md)
