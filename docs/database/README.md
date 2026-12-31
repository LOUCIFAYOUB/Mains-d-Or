# MAIN D’OR database release review

**Deployment complete.** See the [hosted release report](hosted-release.md). Earlier checkpoints below are historical.

**Latest evidence** — [Exam rehearsal and consolidated approval request](exam.md) supersedes the original staging limitations and pending aggregate checks below.

28 December 2026 · Project `cizvigmaxcycxqfdrcoi` · Backend `da5c15d5e5c6d37616975319fd48907bc67f7bec`

**Hold deployment.** The approved access is read-only. No remote rows were sampled, counts of business records were not queried, and no remote state was changed. This review distinguishes deployed metadata from local behavior. The MCP role does not establish the operator's organization role or deployment authority.

## Evidence and differences

The [column and grant reference](contract.md) covers 11 RLS-enabled tables and 81 columns. The exact snapshot includes [columns](columns.json), [41 constraints](constraints.json), [15 indexes](indexes.json), [functions, owners and execution ACLs](functions.json), [13 triggers](triggers.json), [policies](policies.json), [direct table and column grants](grants.json), [buckets](buckets.json), [enums](enums.json) and [Auth probes](auth.json). No public enums were found. Both optional Auth settings returned null. Signup, email confirmation, providers, redirect URLs and mail delivery cannot be inferred. The signup trigger creates a client using name metadata or a fallback. No Auth user records were read.

Compared with the [earlier CSV exports](../backend/), the column set and nullability match. The old default contained literal quotes around client. Live SQL already uses the correct client default. The role remains nullable. The earlier boutique_artisan_id_key is absent and no unique index replaces it. The 32 public policy names and normalized predicates match. **37 = 32 public + 5 storage.objects**, comprising two catalogue reads, two artisan management policies and one administrator boutique-image read. The 13 trigger names remain. Neither snapshot supplies the missing path trigger source.

Of the 16 functions, devenir_artisan is new and four cart definitions changed (add, quantity, remove, checkout). The first add inserts on conflict against unique client_id. Profile locks coordinate cart mutations, checkout and conversion. Checkout locks the cart, lines and ordered products, checks address, approval, active status and stock, snapshots order lines, creates one pending order per boutique and empties the cart transactionally. Payment remains on delivery. Conversion returns void, requires a client with an empty cart and no nonterminal orders, and retains historical orders. Boutique approval is separate. No suspension state is introduced.

The earlier broad anonymous table grants no longer describe live access. Public reads are limited by grants and policies. Authenticated address edits allow libelle, nom_destinataire, rue, ville, code_postal, pays and telephone on own rows. Boutique edits allow nom, description, ville, logo_url and image_url. Approved-shop product edits allow nom, description, categorie_id, prix, stock, actif and image_url. Notification owners can update est_lue only (the database permits either boolean). No direct client write to role, ownership, approval, orders, order lines or cart totals is needed. Cart DML policies do not confer missing table grants. Existing absolute stock updates can overwrite a stale displayed quantity. Re-read after conflicts and consider a separate conditional inventory operation before concurrent manual adjustments.

## Ordered proposals

1. [001 integrity](../../database/proposals/001_integrity.sql) stops on invalid data. A unique owner and a composite foreign key to profile(id,role) enforce one boutique per artisan and prevent demotion while ownership remains. The generated required_role column is always artisan. Review the table rewrite, index cost, extra REST projection and PostgREST relationship discovery in staging. The original simple FK remains. Specify the intended FK on ambiguous embeds. Public products now require both actif and approved boutique. Existing own-product and administrator policies remain. The owner-only name RPC trims input and rejects blank values without granting general profile writes. The role default is reaffirmed.
2. [002 orders](../../database/proposals/002_orders.sql) requires the existing enabled restoration trigger. Verify there is only one such trigger. The previous UPDATE FROM could restore only one matching line per product when historical lines repeat. The replacement sums quantities and locks products in ID order. The new owner-only RPC uses the same order lock as staff transitions. It changes status once and relies on the trigger for all stock restoration. Existing notification triggers and staff transitions remain.
3. [003 media](../../database/proposals/003_media.sql) assumes the two private buckets and five named policies. It adds private avatars, own-column update, four binding triggers and a new validator. It narrows catalogue reads to the current binding, preventing signing of unbound or superseded paths. This is a proposed replacement, not recovered original SQL. No object bytes are modified by migrations.

### HTTP contract and Flutter release gates

Authenticated POST under /rest/v1/rpc/ returns void (normally HTTP 204). The [OpenAPI review extension](../api/openapi.json) keeps new operations separate from runnable requests. [Postman](../api/main-dor-api.postman_collection.json) retains the existing request set. Never run mutation examples against production during review.

| Operation | Inputs | Status and errors |
|---|---|---|
| devenir_artisan | empty object | Deployed. 42501 if unauthorized, P0001 for cart or active order. Require explicit confirmation and refresh profile, navigation and cart afterward. |
| modifier_mon_nom | p_nom text | Proposed 001. 22023 blank or null, 42501 missing own profile. Reload own profile on success. |
| annuler_ma_commande | p_commande_id bigint | Proposed 002. 42501 missing or foreign order, P0001 for nonpending or repeat. No unprivileged stock write. Refresh order, stock and notifications after success or uncertain response. |

[ReviewedContract](../../app/lib/data/service/reviewed_contract.dart) is an opt-in adapter. All capabilities default off. Build it per authenticated session, dispose session-specific caches on logout and inject only after live contract and staging checks. Use edits for existing AddressService, ArtisanService and NotificationService switches after testing all corresponding grants. Use conversion through existing ConversionService with current AuthViewState and explicit confirmation. Enable name after 001, cancellation after 002 and avatar/catalogueMedia independently after 003 and platform validation. Keep existing Cubits, models, guest launch and read services. Wire views to refresh after mutations. The adapter is not enabled in production. The approval flags are release controls, not authorization.

### Image lifecycle

| Private bucket | Relative object path | Binding |
|---|---|---|
| images-produits | boutiqueId/productId/uuid.ext | produit.image_url |
| images-boutiques | boutiqueId/logo/uuid.ext | boutique.logo_url |
| images-boutiques | boutiqueId/couverture/uuid.ext | boutique.image_url |
| avatars | authUid/uuid.ext | profile.avatar_path |

Use positive decimal IDs and lowercase hyphenated UUIDs. JPG/JPEG, PNG and WebP use image/jpeg, image/png and image/webp. Maximum 5,242,880 bytes. Create the row with null binding first, then upload a fresh object without upsert. Compare the previous binding before PATCH. Only after a confirmed change remove the former object using the Storage API. Null clears the binding. Never reuse old paths. On uncertain response, read back before retry. A failed removal can leave an orphan after a successful PATCH. Reconcile unbound objects separately with approval. A path check cannot guarantee file contents or continued object existence.

For guests use ImageService.public with a session-free client and 300-second signed URLs. Renew before expiry. Existing URLs may remain usable until expiry. Do not persist URLs. Only active approved catalogue images should sign for guests. Boutique moderation access stays intact. Avatar access is owner-only pending approval. Test real anonymous signing, wrong-user denial, inactive visibility, logo/cover separation, MIME and size rejection, expiry, replacement and deletion against staging Storage. SQL stubs do not certify any HTTP Storage behavior.

## Decisions outside this migration

| Feature | Current state and decision |
|---|---|
| Multiple images | One product path. Optional ordered child records need explicit limits, ordering and cover selection. |
| Product deletion | Use deactivation. Order lines reference products. No hard delete. Approve an archive design if required. |
| Review edit/delete | Delivered-purchase insert and public reads only. Decide author rights, deadlines and moderation before new grants. |
| Refused boutique | Only pending requests can be decided. With uniqueness, resubmission needs a separately approved transition on the same row. |
| Password recovery | SDK flow exists. Verify callback allowlist, mail delivery and password update UI with staging Auth before release. |
| Dashboard and revenue | Existing count and bounded low-stock view are partial. If approved, aggregate only delivered orders server-side by authorized boutique. Decide date, timezone, currency and period. updated_at is not a delivery ledger. |
| Restart-safe checkout | Atomic checkout is deployed. No durable request key or receipt lookup. Reconcile history before retry. Approve a versioned RPC and persisted per-client key if exactly-once replay is required. |

## Deployment and recovery

1. Obtain explicit schema approval and separate [data regularization approval](regularization.md). Secure an authorized migration operator with table, function, grant and Storage policy privileges. Do not change the MCP restriction. Verify the target, PostgreSQL version, function owners, ACLs, trigger enablement and schema diff immediately before the window.
2. Verify a restorable database backup including roles, policies, grants and functions, plus independent Storage object backups and bucket configuration. Record recovery point and rehearse restore on staging. Freeze writes for final preflight. Run [aggregate preflight](../../database/preflight.sql) only after approval. Stop on any nonzero result. No production regularization is included.
3. Rehearse 001 → 002 → 003 in staging with realistic volumes and schema cache refresh. Check lock duration, PostgREST joins, least privilege and logs. Require platform tests with authorized synthetic guest, client, artisan and admin contexts, including foreign-row denial, signup, recovery, first add, multi-shop checkout, both cancellation races, conversion history and image lifecycle. Apply each file as its own transaction in order after review. Stop at first error.
4. Re-export metadata and compare with expected changes. Verify RLS and grants on every role, stock totals, preserved order history, one restoration trigger, private buckets, active-only guest results and avatar privacy. Enable Flutter gates individually after verification. Monitor rejected requests, failed uploads, lock waits and stock reconciliation.
5. On failure disable gates, pause writes and roll back the open transaction. Prefer a forward fix if reverting visibility would expose inactive products. For all three committed migrations [rollback.sql](../../database/rollback.sql) reverses definitions and refuses bound avatars. Preserve and reconcile avatar references before any destructive reversal. The private bucket is retained intentionally. Do not rerun 003 over it. For partial deployment restore only committed changes from reviewed before-images or restore to an isolated backup and reconcile intervening writes. Never undo valid cancellations by replaying inventory. Reversal restores prior weaknesses and cannot undo business events.

## Local verification

Run `python database/test.py` from the repository root with Docker and postgres:17-alpine. It rebuilds the exported public structures in a disposable network-disabled container with simulated auth.uid(), auth.users and Storage tables. It tests migration refusal, ownership, protected fields, synthetic RLS, RPCs, edits, image bindings, checkout, cancellation, both lock orderings, staff actions and guarded rollback. It never connects to the project. Use `python database/render.py` to regenerate the reference and reversal from the frozen JSON. The separate export.py uses authenticated read-only MCP and replaces local snapshots. Preserve the original release evidence before refreshing.

Flutter backend passed 85 tests (83 existing + 2 new). The isolated guest integration copy passed 89 (87 existing + 2 new). Tests cover closed capability gates and RPC payloads using HTTP fakes. Targeted Dart analysis passed. No full Supabase stack, live write, user registration, credential inspection or platform-level Auth/Storage validation was performed.
