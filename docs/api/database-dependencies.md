# Database dependencies and proposed APIs

**Hosted release, 31 December 2026.** Follow the [current contract and integration guide](hosted.md) for session gates, RPCs, private media and live test coverage. Older availability notes below describe earlier snapshots.

## Live contract review, 28 December 2026

The [database package](../database/README.md) supersedes all earlier assumptions below. First-cart creation, conversion, narrow PATCH grants and two private image buckets are deployed. Signing and real-user writes still await platform tests. Name editing, cancellation, avatar storage and stricter catalogue rules are local proposals. See `x-reviewed-rpcs` in OpenAPI. Postman retains its historical request set without adding executable writes.

## December 2026 contract status

This update supersedes older provisioning assumptions below. The revised PDF was unavailable. The teammate reports first-add cart creation with unchanged RPCs, immediate single-role client conversion via `devenir_artisan()` with an empty cart and no active orders, retained history and separate admin boutique approval. Confirm the definition, response, execution grants, history access and business checks before enabling conversion. No new operation was added to the executable collection.

The reported private buckets are `images-produits` and `images-boutiques`. Store relative paths, sign for display and validate JPEG, PNG or WebP up to 5,242,880 bytes. Confirm anonymous signing on an approved fixture, owner paths, binding permissions and cleanup before enabling writes. Address, boutique, product, price, stock, activation and notification updates remain conditional on effective grants. Verify inactive-product RLS, profile UPDATE and sensitive columns separately. Client cancellation, review and product deletion remain unsupported.


These proposals are for database-owner review. Proposed names are placeholders for design discussion. The exported schema and the supported OpenAPI contract remain the references for deployed operations.

## Priority and ownership

| Gap | What it blocks | Proposed implementation | Owner |
|---|---|---|---|
| Older add RPC required a cart | First-time add and end-to-end cart persistence | Initialize the current user’s cart inside `ajouter_au_panier` under the existing uniqueness constraint | Database teammate |
| Missing active predicate on public product policy | Enforcing visibility for any anonymous Data API client | Add `actif IS TRUE` to the public policy and retain approval check | Database teammate |
| No secure artisan conversion | Self-service artisan onboarding | Confirm approval process and add a narrowly scoped server operation that can assign only `artisan` | Product/team decision, then database teammate |
| No buyer cancellation RPC | Buyer-initiated cancellation from the app | Decide eligible states, then add own-order RPC with row locks and existing stock restoration trigger | Team decides rules. Database teammate implements |
| No profile update policy | Editing profile information | Approve fields, then use an own-row policy with column-level grants or a narrow RPC | Database teammate |
| Effective column permissions unavailable | Address, product and boutique edits and mark-read | Export effective grants and allow only approved columns. Test owner and foreign rows with normal JWTs | Database teammate |
| Password recovery settings unverified | Recovery end to end | Allowlist route and configure mail. Implement SDK recovery callback, new password form and any nonce flow | Database teammate for Auth settings. Frontend and Flutter backend teammates for app integration |
| Storage absent in old export | Uploaded images and replacement/deletion | Provision documented buckets and authorization policies. Confirm URL and file limits | Database teammate, then Flutter backend integration |
| No avatar field or multiple product images | Profile pictures and image galleries | Approve a nullable avatar reference and, separately, a related ordered product-image model | Team approval, then database teammate |
| No authoritative revenue endpoint | Complete period-based statistics | Agree timezone, date field, low-stock threshold and delivered-order revenue convention, then expose scoped SQL aggregate if needed | Team decides semantics. Database teammate implements |
| Product deactivation/deletion or moderation unclear | Artisan product lifecycle and admin moderation | Approve allowed actions and historical order guarantees before adding any permissions | Product/team and database teammate |
| Reviews edit/delete undefined | Revision and moderation of reviews | Confirm requirements, then approve targeted ownership/moderation rules | Product/team and database teammate |

## Cart initialization proposal

Keep the application interface `POST /rest/v1/rpc/ajouter_au_panier` with `p_produit_id` and `p_quantite`. The function already verifies an authenticated `client` and positive quantity. Immediately after those checks, insert a cart for `auth.uid()` with conflict handling on `client_id`. Then select and lock that user’s cart by `client_id` and run the existing active product, stock and quantity logic in the same transaction.

A reviewed SQL fragment inside the existing function could use `INSERT INTO public.panier (client_id) VALUES (auth.uid()) ON CONFLICT (client_id) DO NOTHING`, followed by the existing own-cart `SELECT … FOR UPDATE`. Confirm the unique constraint, schema-qualified names, restricted execution and rollback on product or stock validation failure. Test two concurrent first adds on one fixture account. Reconcile the direct cart grants and policies with the RPC-only contract before release.

## Flutter integration gates

| Priority | Flutter integration | Required approved contract | Current readiness |
|---|---|---|---|
| Release | `ProductService` and direct public REST | Public `produit` policy applies both active and approved-boutique predicates | Flutter predicates exercised live. Generic Data API inactive-row protection still requires an isolated fixture and approved RLS |
| Release | `CartService.add` | Existing `ajouter_au_panier(bigint, integer) → void` initializes the own cart atomically | Existing-cart and first-use rejection paths tested with HTTP fakes |
| Release | `AddressService.edit`, `NotificationService.markRead` | Verified own-row PATCH with address field allowlist and `notification.est_lue` only, returning an authorized row | Corresponding constructor flags default to false |
| Release | `ArtisanService.editBoutique/editProduct/setAvailability/setStock` | Verified narrow UPDATE columns or approved RPC replies. Boutique status and ownership are protected independently of Flutter | Each constructor flag defaults to false. Orders still own checkout stock writes |
| High | `ProfileService` and artisan conversion | Approved editable fields and an audited server decision operation | Current service reads own profile. No write or role assignment ships |
| High | `OrderService` buyer cancellation | Approved owning-client RPC with a documented transition and idempotency result | No buyer mutator. Staff transition integration is tested locally |
| High | `AuthService` and `AuthCubit` | Confirmed callback, allowlist, mail configuration and optional reauthentication behavior | SDK calls and recovery state are integrated. End-to-end recovery requires authorized test mail |
| Medium | `MarketplaceImages` | Confirmed bucket, path ownership, allowed MIME/size, upload and delete responses, URL write semantics | Read signing, validation and simulated replacement. No live Storage writes |
| Medium | `ArtisanService.dashboard` | Agreed time scope and authoritative real revenue aggregate | Exact order count and bounded low-stock page only |
| Product decision | `ReviewService`, artisan product lifecycle | Approved edit/delete policies, order-history preservation and moderation rules | Public read and eligible insert only for reviews. No product deletion |

## Public product visibility proposal

Update the exported public product SELECT policy so its row predicate is:

~~~sql
actif IS TRUE
AND EXISTS (
  SELECT 1
  FROM public.boutique AS b
  WHERE b.id = produit.boutique_id
    AND b.statut = 'approuvee'
)
~~~

Keep owner and admin visibility policies explicit. PostgreSQL combines applicable permissive policies with OR, so audit all exposed SELECT policies and grants when checking anonymous visibility. Use a known inactive product in an approved boutique as a fixture. Catalogue client filters remain useful for consistent application behavior across roles.

## Artisan conversion and role management proposal

If the team approves self-service requests, use a proposed request submission and an admin-only decision RPC. The request must derive its caller from `auth.uid()` and require the current database role `client`. An admin-only decision takes an approved request identifier, locks the request and target profile, verifies that the target is still a client, and assigns the literal role `artisan` on approval. Return a stable result and audit the decision. Keep `admin` assignment out of the app. If the team prefers manual onboarding, define the authorized back-office process before offering an app control.

Review `profile.role` defaults and constraints after checking historical rows. The exported signup trigger already stores `client` explicitly. For permitted profile edits, use a column allowlist such as `nom` only if the team approves it. Derive the row from the caller’s UUID and keep role, ID and timestamps controlled by the server.

## Buyer order cancellation proposal

A possible endpoint is `POST /rest/v1/rpc/annuler_ma_commande` with `p_commande_id` once the team approves its rules. Verify `client` and ownership, lock the same order row used by the current status function, recheck eligible states under the lock, and transition to `annulee` once. The existing trigger performs stock restoration. Keep the owning artisan/admin transition path separate. Decide how to handle an already-cancelled order, e.g. a stable conflict or an idempotent result. Add an isolated concurrency check for competing fulfilment and cancellation. The checkout RPC remains responsible for order splitting, delivery snapshots and inventory updates.

## Effective grants and write guardrails

For `adresse`, `produit` and `notification`, export effective UPDATE grants including column-level grants, then compare them with each existing policy. Confirm `notification.est_lue` as the sole user-modifiable notification field. For `boutique`, the exported owner policy permits UPDATE with ownership as its check and the export contains a table-wide grant. If deployed as exported, restriction at the application layer leaves a direct Data API path for fields such as `statut`. Revoke table-wide UPDATE where necessary before assigning narrow column privileges. Agree on an allowlist for descriptive fields and verify that only the admin RPC can approve or refuse. Use explicit tests for protected columns, including `profile.role`, shop status, order status, ownership and inventory. Use the admin/owner data views only for intended scopes.

Review routine ownership, search paths and default grants for every security-definer function. Keep public access off internal trigger functions unless needed by an identified caller. Verify TRUNCATE/TRIGGER grants independently from RLS and data API exposure. Resolve these issues in database review, then update the metadata snapshots.

## Storage and images

The export contains no Storage buckets or policies. Product `image_url` and boutique `logo_url` and `image_url` are optional metadata fields. Existing absolute URLs are already passed to the app. The newer secondary report names private buckets `images-produits` and `images-boutiques`. Persist relative paths only.

These platform routes become relevant once the bucket and object policies exist. The path variables stand for an approved bucket and an encoded object key.

| Operation | Storage route | Inputs and result |
|---|---|---|
| Read published image | `GET /storage/v1/object/public/{bucket}/{path}` | Public bucket, image bytes on success. Use the stored URL when one already exists |
| Upload | `POST /storage/v1/object/{bucket}/{path}` | Publishable key, owning user JWT and file body with the appropriate MIME type. Expect object metadata on success |
| Replace at an existing key, if approved | `PUT /storage/v1/object/{bucket}/{path}` | Same headers and file constraints plus overwrite permissions. Prefer the new-object sequence below for the app |
| Remove owned image | `DELETE /storage/v1/object/{bucket}/{path}` | Publishable key and owning user JWT. Expect deletion response on success |

Confirm platform responses on the isolated project and verify denial for a foreign owner, wrong MIME type, oversized file and missing object. [Storage REST routes](https://supabase.com/docs/reference/self-hosting-storage/empty-a-bucket)

Use Supabase Storage when the owner has created the buckets and configured policies. A proposed object layout uses owner-scoped storage paths with unique immutable filenames. Public reads must be approved for the chosen asset types. For uploads, replacement and deletion, verify the authenticated owner’s relationship to the referenced product or boutique, enforce bucket MIME and size limits, and restrict object paths by policy. For replacement, upload a new unique object, update the database URL using an authorized field write, then delete the original object. Keep a cleanup path for the new object if the metadata write fails. For deletion, define who can clear the database URL and what is safe to remove. An Edge Function would be justified only if server-side processing or cross-service orchestration requires it. The app can use the Storage SDK after the policies exist. [Storage access control](https://supabase.com/docs/guides/storage/security/access-control)

If avatars or galleries are approved, add schema, ownership rules and lifecycle tests. Keep the current single-image response contract until a migration and frontend rollout are agreed.

## Dashboard proposal

Existing authorized reads can count orders and display low-stock rows. A page subtotal over `livree` orders cannot be reported as full revenue. Confirm whether a period uses order creation or delivery time. The snapshot exposes an order creation and update timestamp and does not expose a dedicated delivery timestamp. For a proposed artisan aggregate, accept and validate a bounded interval, derive the boutique from the artisan’s UUID, and return scoped order counts and numeric totals. Under the current cash-on-delivery convention, `livree` counts as paid. Use a dedicated delivery timestamp if the agreed metric needs authoritative delivery-time grouping. Prefer SQL/RPC for this data-local aggregate.
