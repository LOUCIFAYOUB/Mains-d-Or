# Main d’Or — Backend contract

## December 2026 contract status

This update supersedes older provisioning assumptions below. The revised PDF was unavailable. The teammate reports first-add cart creation with unchanged RPCs, immediate single-role client conversion via `devenir_artisan()` with an empty cart and no active orders, retained history and separate admin boutique approval. Confirm the definition, response, execution grants, history access and business checks before enabling conversion. No new operation was added to the executable collection.

The reported private buckets are `images-produits` and `images-boutiques`. Store relative paths, sign for display and validate JPEG, PNG or WebP up to 5,242,880 bytes. Confirm anonymous signing on an approved fixture, owner paths, binding permissions and cleanup before enabling writes. Address, boutique, product, price, stock, activation and notification updates remain conditional on effective grants. Verify inactive-product RLS, profile UPDATE and sensitive columns separately. Client cancellation, review and product deletion remain unsupported.

Snapshot: 25 November 2026. Read-only metadata; not a migration or proof of runtime security. Latest team decisions override the original requirements where explicitly noted. Revalidate metadata after database changes.

## Working boundaries
- Repository root F:/FlutterProjects/main_d_or; Flutter app under app/. Work on main only. Preserve existing unstaged auth_service.dart and main.dart changes and untracked root leftovers. No deletion, reset, stash, commit, push or branch creation without explicit approval. Check git status and diffs first; remote freshness not confirmed.
- Database teammate owns schema, grants, policies, functions, triggers and Storage. No SQL mutations, migrations, dashboard changes or privileged credentials. Frontend teammate owns screens/router; coordinate shared files. Only publishable/anon key in Flutter. Never log tokens, passwords or personal data.
- Flutter, supabase_flutter, flutter_bloc, go_router; inspect installed versions before changing dependencies. Prefer feature-based data/domain/presentation separation and injected client/repositories; avoid unnecessary rewrites. Preserve existing AuthService API where feasible.

## Sources
CSV files alongside this contract are the exported snapshot, except trigger and function-permission CSVs which are transcriptions of pasted results (selected fields only). No Storage buckets or policies existed at export. Original cahier des charges and UML remain design references; current database names and updated rules take precedence. Exact original class diagram was not recovered. Auth settings and effective column grants not verified.

## Business rules
- Public browsing of approved boutiques and visible products; authentication required for checkout. Roles client, artisan, admin. New accounts always client; pass nom as signup metadata. Never accept privileged role from client metadata. Read profile after auth, handle missing/null/unknown role safely.
- At most one boutique per artisan; pending approval before publication. Admin approves/refuses via RPC; no suspension feature. One persistent cart per client; one order per boutique, even if cart spans boutiques. Cash on delivery only; delivered means paid by business convention, no independent payment status or paiement table.
- Use actual French singular table/column names; UUID profile identifiers, bigint other IDs, numeric prices, timestamptz dates, JSONB delivery snapshot. Respect nullable fields/defaults/identity in columns CSV. Do not invent avatar or multi-image columns.

## RPC interface (all seven require authenticated EXECUTE)
| Function | Parameters | Result | Authorization / behavior |
|---|---|---|---|
| ajouter_au_panier | p_produit_id bigint, p_quantite integer | void | client; positive quantity, active product, approved shop, stock check; older export requires existing cart, first-add initialization reported later |
| modifier_quantite_panier | p_produit_id bigint, p_quantite integer | void | client; sets positive quantity, validates stock |
| supprimer_du_panier | p_produit_id bigint | void | client; removes own cart line |
| valider_panier | p_adresse_id bigint | void | client; verifies address ownership, locks cart/products, creates one order per boutique, snapshots names/prices/address, reduces stock, clears cart atomically |
| changer_statut_commande | p_commande_id bigint, p_nouveau_statut text | void | admin or owning artisan; validates transitions |
| traiter_boutique | p_boutique_id bigint, p_statut text | void | admin; pending boutique to approuvee/refusee |
| client_a_achete_produit | p_client_id uuid, p_produit_id bigint | boolean | own delivered purchase |

Order transitions: en_attente → confirmee or annulee; confirmee → en_preparation or annulee; en_preparation → expediee or annulee; expediee → livree. No client cancellation RPC currently. Do not bypass transitions. Checkout returns void, refresh orders/cart afterward; avoid duplicate submissions and automatic retries of ambiguous mutations.

## Automatic behavior
13 enabled triggers: signup profile, 7 updated_at triggers, boutique request/status notifications, order creation/status notifications, stock restoration on cancellation. Do not duplicate these in Dart. verrouiller_panier is unused intentionally; RPCs lock carts themselves. Trigger functions are not Flutter RPC endpoints.

## Feature scope and blockers
- Auth: signup, login/logout, session restoration, auth events, role lookup; password reset integration needs redirect/auth configuration verification. Separate auth failure from profile lookup failure. No direct role changes. Artisan transition RPC planned, not available.
- Catalogue: approved shops/products, categories, details, pagination, keyword search, category/price/city filters. Verify actual public policy conditions and grants. Handle inactive products and empty results.
- Profile: own read; no profile update policy in snapshot. Addresses: own CRUD subject to policies/grants. No avatar column. Do not claim unsupported profile edits.
- Cart: read own cart/lines, empty state if no cart, totals for display only; mutations exclusively via RPC. First-use creation intended but exported ajouter_au_panier raises Panier introuvable when missing. Database teammate must fix; do not insert cart directly. Existing-cart integration may proceed with approved test data.
- Orders: own history/details; artisan received orders; admin reads as allowed. Checkout and status RPC only. Buyer cancellation in original F23 unsupported, clarify. No payment gateway.
- Artisan: own boutique creation (en_attente) and permitted descriptive edits; own product creation/update subject to approval. No direct status writes. Product deletion/moderation not confirmed; do not substitute soft deletion without team agreement. Dashboard statistics from authorized data; define revenue convention before claiming revenue.
- Reviews: public read, client insert after delivered purchase; one review per product/client. Notifications: own read and mark est_lue only; no push delivery confirmed.
- Admin: read shops/products/orders as permitted; approve/refuse via RPC. User management, category writes and product moderation not supported by verified policies; clarify. Statistics only from authorized queries.
- Storage: teammate plans buckets produits and boutiques, public catalogue reads and owner-only writes. Both absent at export; no policies. Do not create or call assumed buckets. Product has one image_url, boutique logo_url and image_url; multiple product images and avatars not supported by current schema.

## Security review pending (database teammate)
RLS enabled on all 11 tables, not forced. RLS alone does not prove security. 105 direct table grant rows, 32 policies. Verify effective column grants and direct writes, especially boutique.statut, profile.role, notification fields, cart lines. Existing cart write policies remain in snapshot despite RPC-only intended contract. Check TRUNCATE/TRIGGER grants and trigger-function EXECUTE grants; no exploitation tests against shared data. Profile.role nullable and default contains literal quotes; signup trigger supplies client explicitly. Report findings, do not change SQL. Verify permissions and negative tests with dedicated accounts before release.

## Implementation sequence and acceptance
1. Inspect repo/diffs, propose minimal file plan. Foundation/auth first: injected Supabase client, typed auth/profile states, restore sessions, handle missing profile, loading/error states, no raw sensitive logs. Check Android release INTERNET permission and coordinate manifest change. Do not replace teammate UI. Password reset only with confirmed redirect configuration.
2. Catalogue, categories, boutiques and addresses; typed models and repositories based on CSV. 3. Cart/orders/reviews/notifications. 4. Artisan/admin supported features. 5. Integrate frontend and test. Stop at each phase for review; do not implement blocked features by guessing.
- Run flutter analyze and flutter test from app/; repair stale tests within approved scope. Unit tests with mocks/fakes, no live writes by default. Report commands, results, changed files, blockers, and proposed next steps. Live integration tests require approval and dedicated test accounts/data; no real user/order mutations. Test guest visibility, ownership isolation, role escalation rejection, stock limits, multi-shop checkout, duplicate requests, transitions, cancellation restoration and notification ownership. Never claim unrun tests passed.

## Schema index

### adresse

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| client_id | uuid | NO | null |
| libelle | text | NO | null |
| nom_destinataire | text | NO | null |
| rue | text | NO | null |
| ville | text | NO | null |
| code_postal | text | YES | null |
| pays | text | NO | 'Maroc'::text |
| telephone | text | NO | null |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

### avis

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| client_id | uuid | NO | null |
| produit_id | bigint | NO | null |
| note | integer | NO | null |
| commentaire | text | YES | null |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

### boutique

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| artisan_id | uuid | NO | null |
| nom | text | NO | null |
| description | text | YES | null |
| ville | text | NO | null |
| logo_url | text | YES | null |
| image_url | text | YES | null |
| statut | text | NO | 'en_attente'::text |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

### categorie

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| nom | text | NO | null |
| description | text | YES | null |
| image_url | text | YES | null |
| created_at | timestamp with time zone | NO | now() |

### commande

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| client_id | uuid | NO | null |
| boutique_id | bigint | NO | null |
| montant_total | numeric | NO | null |
| statut | text | NO | 'en_attente'::text |
| adresse_livraison | jsonb | NO | null |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

### ligne_commande

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| commande_id | bigint | NO | null |
| produit_id | bigint | NO | null |
| nom_produit | text | NO | null |
| quantite | integer | NO | null |
| prix_unitaire | numeric | NO | null |
| created_at | timestamp with time zone | NO | now() |

### ligne_panier

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| panier_id | bigint | NO | null |
| produit_id | bigint | NO | null |
| quantite | integer | NO | 1 |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

### notification

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| utilisateur_id | uuid | NO | null |
| titre | text | NO | null |
| message | text | NO | null |
| type | text | NO | null |
| reference_id | bigint | YES | null |
| est_lue | boolean | NO | false |
| created_at | timestamp with time zone | NO | now() |

### panier

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | ALWAYS |
| client_id | uuid | NO | null |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

### produit

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | bigint | NO | BY DEFAULT |
| boutique_id | bigint | NO | null |
| categorie_id | bigint | NO | null |
| nom | text | NO | null |
| description | text | YES | null |
| prix | numeric | NO | null |
| stock | integer | NO | 0 |
| image_url | text | YES | null |
| created_at | timestamp with time zone | YES | now() |
| actif | boolean | NO | true |
| updated_at | timestamp with time zone | NO | now() |

### profile

| Column | Type | Nullable | Default / identity |
|---|---|---|---|
| id | uuid | NO | null |
| created_at | timestamp with time zone | NO | now() |
| nom | text | NO | null |
| role | text | YES | '''client'''::text |

## Guest-first marketplace amendment

On first launch, open the public marketplace while Supabase restores any saved session. Catalogue data can load independently of Auth and profile reads. The publishable key identifies the public client. Browsing creates no anonymous Auth account. The public data flow is categories, approved boutiques, active products in approved boutiques, search and filters, product and boutique details, their permitted image URLs and public product reviews.

The server cart, address book, checkout, order history, notifications, review creation, profile edits, artisan onboarding, boutique creation and staff views require a real user session. The front end must wait for a verified profile and role before resuming a protected destination. Credentials, raw redirects and executable actions are never stored as intents. The guest flow keeps the existing server cart architecture.

The exported product SELECT policy still lacks the public active predicate. Flutter uses explicit active and approved-boutique filters, while the database owner must verify and enforce visibility in RLS.

The new requirement names private buckets `images-produits` and `images-boutiques` and the proposed conversion entry `devenir_artisan()`. The checked-in metadata does not include their updated definitions, grants or policies. Neither endpoint is enabled in this app or API package until the updated contract and fixture results reach the team.
