# MAIN D’OR · Final migration review

The [exam package](exam.md) supersedes the earlier staging limitations below. Live remote approval remains pending.

28 December 2026 · cizvigmaxcycxqfdrcoi · **NO-GO for production**

This supersedes the pending preflight sections of the [technical report](README.md) and [regularization plan](regularization.md). The original [schema reference](contract.md) describes the remote baseline. No credentials or individual records are included. The checks were separate aggregate queries through the project-scoped MCP connection with transaction_read_only on. Recheck in the release window since these results are not a single frozen snapshot.

## Live preflight

| Check | Observed | Decision |
|---|---:|---|
| Null profile roles | 0 | Ready for NOT NULL |
| Missing owner profiles | 0 | Existing simple FK remains |
| Non-artisan ownership | 3 boutiques, 3 distinct owners | Block 001. Two client owners and one admin owner. All three boutiques approved |
| Duplicate owner groups | 0 | No duplicate cleanup indicated |
| Malformed or wrong-prefix image bindings | 7 | Block 003. Four product images and three covers. No logo failures |
| Correctly formatted bindings without an object | 0 | Format evaluated first. Presence of the original seven objects is unknown |
| Compatible existing private buckets | 2 | 5 MiB, JPEG, PNG, WebP |
| Existing avatars bucket | 0 | No bucket collision |
| Active stock restoration triggers | 1 | Required by 002 |
| Public constraints and combined policies | 41 and 37 | Matches baseline counts |
| Proposed function name collisions | 0 | Name, cancellation and binding validator absent |

The live schema lacks four intended protections. These are role NOT NULL, unique boutique owner, the supporting profile(id,role) unique key and the composite artisan-role FK. The supporting key is a dependency of the proposed implementation. The existing role default is correct. There is no evidence that all seven image bindings can be repaired by renaming. Do not add the three ownership cases and seven bindings as a unique business-record count.

## Resolution and review gates

- Ownership. Privately verify actual proprietors with an authorized data steward. If the recorded link is wrong, propose a separately approved correction to a verified artisan with no other shop. If a client truly became an artisan, verify consent, cart, open orders and history before considering the established conversion process. Preserve administrator access. Never demote the administrator as a batch repair. If an organization-owned shop is legitimate, defer 001 and seek an explicit model decision. Do not infer the correct owner from account role.
- Images. Preserve the original mapping and files with restricted access. Match each binding to a verified file and owner. Copy via Storage to a fresh canonical path, verify contents, size, MIME, owner and rendering, then conditionally rebind after approval. For unavailable files request a replacement or explicit approval to clear a binding. Never fetch an arbitrary legacy URL as part of automated repair. Keep old objects for recovery. See [case controls](regularization.md).
- Require zero unresolved cases before releasing the bundle. The aggregate preflight itself cannot authorize remediation. No regularization statement is included.

## Ordered release inventory

| Version in candidate archive | Source | Review |
|---|---|---|
| 20261228000001 | [001](../../database/proposals/001_integrity.sql) | Transaction locks profiles and boutiques. Rejects incompatible rows. Adds constraints, generated required_role, active product predicate and own-name RPC. Assess rewrite time on a staging copy. |
| 20261228000002 | [002](../../database/proposals/002_orders.sql) | Preserves existing staff RPC signatures. Requires one enabled restoration trigger, locks the order during cancellation, aggregates repeated product lines. No second stock update. |
| 20261228000003 | [003](../../database/proposals/003_media.sql) | Requires existing catalogue policies and private buckets. Rejects incompatible legacy bindings. Adds owner-only avatars and checks new paths. Drain Storage writes before preflight and through commit. |

All three files have transaction boundaries and five-second lock timeouts. Stop on the first failed file. Each earlier commit survives a later failure. Verify SQL runner transaction handling in staging. Do not wrap all files in another transaction or execute both the source and candidate copies.

The published Flutter services use explicit projections and retain their RPC signatures. The product-to-boutique join is unaffected by a second boutique-to-profile FK. No current direct profile embed was found in services. Additional required_role and avatar_path fields affect wildcard consumers. Test PostgREST schema refresh and name the original relationship explicitly for any ambiguous boutique-to-profile embed. Test malformed legacy references before media enforcement. SQL and Storage writes are separate transactions. A deleted object or expired signature still requires fallback handling. Existing signed URLs can survive a policy change until expiry.

## Staging evidence

Docker Desktop Linux 29.9.2 had 4,052,279,296 bytes of engine memory and one active container. Its virtual disk resides on C: with 4,068,847,616 bytes free. F: had 123,938,045,952 bytes free. No Supabase service image set was cached. [Supabase Docker sizing](https://supabase.com/docs/guides/self-hosting/docker) lists 40 GB SSD and 4 GB RAM minimum, 80 GB and 8 GB recommended for the self-hosted stack. Reserving 40 decimal GB of additional free capacity on C: would require **35,931,152,384 more bytes** at measurement time. This is a planning threshold, not an exact CLI pull-size claim. The installed CLI has no fixed verified incremental requirement for this machine.

Do not start the full stack on the current system drive. Prefer an independent Docker host or a separate VM with its virtual disk on F: and sufficient host memory. Alternatively schedule an approved Docker Desktop disk relocation after backing up existing workloads. A dedicated hosted staging project is another option subject to authorization and cost. No Docker settings, unrelated images or volumes were changed.

Replayed final proposals using python database/test.py on network-disabled postgres:17-alpine. Passed baseline reconstruction, rejection of invalid ownership, duplicate trigger and malformed/missing-object fixtures, valid migration sequence, guest/owner/admin visibility, profile and edit restrictions, simulated object bindings, checkout rollback, two-boutique checkout, both confirmation/cancellation lock orderings, stock reconciliation, conversion history and guarded rollback preserving five orders. The synthetic Auth and Storage tables do not implement live HTTP services. The earlier 85 backend and 89 combined tests were not rerun for this SQL-only revision.

Before release restore a sanitized schema baseline including existing migrations, Storage policies, Auth signup trigger, functions and grants in isolated staging. Do not apply these deltas to a blank database. Run real signup, recovery email and deep-link tests, guest signing without a session, wrong-account denials, oversized/type rejection, avatar privacy, replacement, deletion, expiry and cache refresh. Use staging-only test identities. Rehearse backup restoration, rollback and the full Flutter smoke suite. None of these platform tests is certified here.

## Deployment authority and procedure

The read-only MCP endpoint remains unchanged. The CLI has no verified project login and dashboard access was unavailable to this environment. Personal deployment permission is unconfirmed. Check the invited account in the organization's Team settings and confirm project scope under [Supabase access control](https://supabase.com/docs/guides/platform/access-control). An authorized operator must have project write access and database rights to manage the relevant objects, owners, grants, triggers, functions and Storage policies. A read-only account cannot deploy. Use a separate authorized operator if required.

1. Obtain explicit case approvals and staging infrastructure approval. Preserve a verified database backup or PITR point, private exports of affected mappings, migration history, policies and configuration, plus a separate Storage object backup. Prove restore before changes.
2. Use [Supabase CLI migrations](https://supabase.com/docs/guides/deployment/database-migrations) after personal browser sign-in through the CLI and secure credential entry when prompted. No secrets in chat, Git, command arguments or the archive. Check target identity and migration history first. The existing project MCP authorization is independent.
3. Verify SHA256SUMS. Integrate only the candidate migration files into an authorized working copy of the actual migration history. The proposed timestamps must be free and later than deployed versions. Stop on divergence. Never mark migrations applied merely to silence drift. With installed CLI 3.8.0 use an explicit target and db push --dry-run --remote=<ref> in staging first. Require exactly these three files. Dry run only lists pending migrations. Execute on staging only after authorization.
4. Obtain separate written production deployment approval after staging evidence and data reconciliation. Freeze affected writes. Recheck the target, before-images, [preflight](../../database/preflight.sql), transaction timeouts and reviewed dry run. Have the approved operator apply the exact sequence through CLI db push with the explicit production ref. No production command was run.
5. Verify migration history, generated FK, default, grants, policy predicates, single stock trigger, private buckets and schema cache. Compare pre/post counts for profile, boutique and order history without exposing identities. Verify guest inactive exclusion, owner and admin access. Use approved fixtures for write checks only. Monitor stock discrepancies, failed signing and API errors before releasing gates.

## Recovery and Flutter activation

Disable gates and drain writes on failure. Roll back an open transaction. For partial commits restore only the completed definitions from the verified pre-change snapshot or apply a reviewed forward correction. [Full rollback](../../database/rollback.sql) requires all three files applied and zero bound avatar paths. It keeps the private bucket and blobs, so reconcile before another 003 attempt. It restores older, weaker visibility and stock logic. Keep catalogue access restricted during recovery. It cannot recover changed names, previous paths, deleted blobs, historical role/ownership changes, cancellation notifications or old inventory. Reconcile business events from backups and history in isolation. Do not blindly replay stock credits or restore over later valid orders. Reconcile CLI migration history after any recovery.

Use ReviewedContract per session. Keep all switches off by default. Verify owner and foreign-row behavior before edits or conversion. Enable name after 001, cancellation after 002 and avatar/catalogueMedia separately after 003 and live platform checks. Refresh profile, orders, inventory and relevant image caches after changes. Disable the affected capability first on regression.

## Remaining product decisions

Classification follows the [backend contract](../backend/BACKEND_CONTRACT.md) and [screen mapping](../backend/SCREEN_BACKEND_MAPPING.md). These are planning recommendations, not additional migrations.

| Feature | Classification | Implementation and acceptance |
|---|---|---|
| Multiple product images | Optional, approval needed | Agree limits, cover and ordering. Add ordered child rows and per-image ownership policies. Backfill single-path compatibility and test reorder/delete without orphaning files. |
| Deactivation and retained history | Required for current availability workflow | Use existing actif switch on owned approved products. Verify guest exclusion, blocked checkout, order snapshots and later cancellation. No hard deletion. |
| Edit/delete reviews | Approval needed | Decide editing window, re-review rights and moderation. Restrict to author and editable fields. Preserve purchase eligibility and test foreign denials. |
| Refused shop resubmission | Approval needed | Agree allowed corrections and audit retention. If accepted, lock the existing refused row, verify owner and transition only to pending with one notification. |
| Owner-only avatars | Required by proposed media scope | Verify owner-only sign, upload, replace and clear. Reject unrelated users and anonymous reads. Release only after 003. |
| Password recovery | Required for mapped Auth flow | Wire recovery callback and password form, verify redirect allowlist, email delivery, session recovery, expired links and nonce handling. |
| Delivered revenue | Approval needed for reporting semantics | Agree delivery timestamp, timezone, period and currency. Aggregate only delivered orders for authorized boutiques. Reconcile totals against fixtures, excluding cancelled orders. |
| Persistent checkout idempotency | Recommended reliability enhancement, approval needed | Persist one request identifier before submit. Add an atomic per-client receipt and payload match in a versioned checkout RPC. Return the original order IDs on retry. Test timeouts, concurrent retries, account changes and application restarts. |
