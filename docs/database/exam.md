# MAIN D’OR · Exam rehearsal and change request

Target cizvigmaxcycxqfdrcoi. **Approval pending. No remote changes.** This document supersedes the staging and demonstration assumptions in [the earlier release review](release-review.md). See [baseline](contract.md), [migration dependencies](README.md) and [Flutter integration](../api/frontend-integration.md).

## Validation evidence and limits

The isolated Ubuntu instance is installed under F:\MainDorExamStage. Docker Desktop's virtual disk and existing workloads were left in place. Supabase CLI 3.8.0 started PostgreSQL, Kong, GoTrue, PostgREST, Storage and Mailpit. Ancillary services such as Studio, analytics, Edge Runtime, Realtime and the connection pooler are outside this rehearsal. This is a synthetic reconstruction of the public schema, not a copy of the remote project or production Auth settings.

All three proposals applied successfully to the real local Supabase stack. The local HTTP scenario passed signup, login, password recovery email delivery to Mailpit, own-name change, artisan conversion, pending boutique visibility, administrator approval, boutique and product edits, guest search/filtering, deactivation, reactivation, private product and cover uploads, guest signing, avatar replacement and removal of the old file, foreign avatar denial, checkout, repeat cancellation rejection, stock restoration, fulfillment through delivery, review insertion, notification read and artisan order count. The separate PostgreSQL suite passed the 3-owner and 7-binding correction, transaction races, stock checks, invalid fixtures and guarded rollback. The Flutter visitor smoke test passed against real local PostgREST and Storage. Production callback handling, live mail delivery, physical device UI and personal deployment permissions remain unverified.

For the Windows host use http://127.0.0.1:54321 with the local anonymous key supplied at runtime and ImageService.public(client, localExam: true). This exception is limited to that loopback origin. Do not substitute a production API key or save the CLI status output. The app's default backend target remains unchanged. The running services contain only synthetic data. Do not expose local ports publicly.

To prepare new human-operated accounts, use the interactive option in the MainDorExam terminal. It prompts privately for separate local-only passwords for buyer, maker, moderator and a spare conversion client. It seeds a new scenario instead of overwriting a previous cohort. Keep the supplied addresses and chosen passwords in a private password manager. Automated testing uses random disposable credentials. The administrator assignment in this script is for the isolated local database only.

```sh
cd /root/exam
export DOCKER_HOST=unix:///run/exam.sock
python3 -B /mnt/f/FlutterProjects/main_d_or/database/exam/exam_platform.py --interactive
```

To launch after a restart use a separate WSL terminal with bash /mnt/f/FlutterProjects/main_d_or/database/exam/start.sh inside MainDorExam. Do not repeat --install. No migration history, backup or staging fixture should be copied blindly to production. See the release review for the authorized CLI procedure.

### Final local results

| Check | Result |
|---|---|
| Flutter backend | 87 passed |
| Combined frontend and backend copy | 91 passed |
| Additional Flutter to local Supabase smoke test | 1 passed |
| Targeted Dart analysis | No issues |
| Static API validation | 30 OpenAPI method/path pairs, 112 Postman requests |
| PostgreSQL rehearsal | Passed including correction, triggers, foreign keys, row locks and rollback |
| Live project | Read-only MCP preserved. No personal CLI session verified. No deployment |

## Correction scope

The three approved demo boutiques with incompatible owners have four products across three categories. The aggregate check found zero dependent orders, order lines, reviews and cart lines. There is one unassigned artisan. These counts do not establish consent, suitable credentials or that this artisan is meant for the exam. Keep all current roles, including the administrator. Use three dedicated demo artisans by default, or use the existing unassigned artisan only if explicitly designated and prepare two more. Use the regular Auth signup and conversion path with empty carts and no active orders. Keep another owner-free client for the conversion demo. Never create a privileged account by setting signup metadata.

All seven current non-null references are web links. None is a matching object name in the two private buckets. This does not establish whether links still resolve. Retain their original values in a protected backup, never in the package. During approved preparation, verify reuse rights and inspect the actual files in a controlled environment. Do not fetch arbitrary database URLs automatically. Prefer the original if usable. Otherwise use the seven original geometric placeholders in database/exam, one per reference. They are generated from code, free of third-party artwork. No category, product, price, stock or boutique ID change is needed.

## Decision requested for the remote window

1. Authorize the inventory and backup of just the affected identifiers and original bindings in restricted operator storage. Include product-to-category keys, owner IDs and roles, media objects and pre-change grants. Record PITR point, backup checksum and restore rehearsal separately. Freeze affected app writes and Storage mutations. Recheck dependencies and counts. Cancel on drift.
2. Authorize creation of three designated artisan demo accounts through Auth if no existing account is designated. Record identities in a private manifest. Obtain operator approval of exact mappings before running updates. Do not repurpose the administrator. Keep an existing administrator for the demonstration.
3. Upload four product and three cover objects using a trusted authorized Storage operator before rebinding. Use a fresh lowercase UUID for every filename. Keep images-produits/{shop}/{product}/{uuid}.png and images-boutiques/{shop}/couverture/{uuid}.png private. Store only the relative part after the bucket. Use matching extensions for JPEG and WebP. Limit each to 5 MiB. Confirm object existence, owner intent and MIME. Never overwrite, expose credentials or delete a source on failed binding.
4. In a restricted operator transaction load two session-local temp tables with ON COMMIT DROP. owner_map contains shop bigint, previous uuid, replacement uuid. media_map contains kind text (product or cover), row_id bigint, previous text and replacement text. Supply verified values privately, never edit the checked-in SQL with identities. Execute [regularize.sql](../../database/exam/regularize.sql) once. It checks current owners, distinct free artisans, relationships, old bindings and destination objects. Before commit run aggregate checks in the same transaction without the wrapper in preflight.sql, confirm 3 approved shops, 4 products and 3 categories in scope and unchanged roles. Roll back on any discrepancy. Never execute rehearse.sql against the remote.
5. After the mapping transaction and clean preflight, reconcile CLI history, verify proposed timestamps and dry-run exactly the three candidate files. Apply 001 integrity, 002 orders, 003 media in order once through an approved operator. Never deploy the simulation, bootstrap SQL or local account setup. Recheck generated fields and FK discovery, REST projections, grants, name editing, cancellation, signing and private avatar rules before enabling gates. Keep MCP read-only throughout.
6. On failure disable gates, pause writes, roll back open work and restore only affected definitions. Full [rollback](../../database/rollback.sql) requires no bound avatars and reverses all three migrations. It retains the bucket. Reversing ownership back to a non-artisan requires first resolving the composite FK. Prefer forward repair. Restore old paths only from the signed-off backup and after resolving incompatible validators. Restore files via Storage API. Do not delete accounts, orphan files or new orders automatically. A schema rollback cannot restore Auth identities or undo valid cancellations and inventory changes.

## Exam scenarios

Use synthetic accounts only. Keep credentials in an approved local password manager, not in this package. The automated rehearsal uses unique throwaway identities and does not expose their credentials.

| Step | Actor and action | Evidence to show |
|---|---|---|
| 1 | Visitor opens catalogue and searches by name and category | Approved active products and signed images without login |
| 2 | Client registers, signs in and opens recovery | Client role, recovery email and callback. Never display a recovery code to the audience |
| 3 | Client changes name and uploads avatar | Updated profile, no public avatar signing |
| 4 | Client creates address, adds two units, checks out | First cart, one order per shop, delivery snapshot and decreased stock. Payment on delivery |
| 5 | Client cancels pending order and attempts again | History preserved, stock restored once |
| 6 | A separate client converts with explicit confirmation | Empty cart and no open orders, profile refresh to artisan |
| 7 | Artisan requests a boutique, administrator approves | Pending then approved, no second shop |
| 8 | Artisan creates and edits a product, uploads image and deactivates it | Guest no longer sees it, artisan retains access, historical lines remain. Reactivate for checkout |
| 9 | Buyer orders again and artisan advances through confirmed, preparing, shipped and delivered | Legal transitions, notifications, count and stock |
| 10 | Buyer submits review and marks notification read | Delivered purchase eligibility, unread count refresh |
| 11 | Artisan opens dashboard | Authorized order count and bounded low-stock results. Do not call the limited list a revenue figure |

## Scope and implementation

Guest, signup/login, recovery, profile, conversion, approval, one primary product image, catalogue, cart, checkout, pending cancellation, fulfillment, reviews, notifications and basic dashboard are the exam paths. Deactivation deliberately replaces physical deletion to preserve order lines. No suspension or online payment. Existing specifications do not establish a mandatory multi-image gallery. Secondary images, review mutation, refusal resubmission, revenue periods and durable checkout keys remain optional or decision-dependent. No unapproved business rule was added.

[Session wiring](../api/frontend-integration.md) uses AccountRepository and AccountCubit, plus OrderDetailsCubit.cancelPending. Rebuild per account. No capability is enabled by the package. Verify recovery callback handling and production mail separately. Existing Flutter screens still need their normal frontend wiring. Use the public client for visitor URLs. Do not share avatar caches across sessions.

## Local-only reproduction

The MainDorExam WSL distribution and Docker engine reside on F:. The Docker socket is unix:///run/exam.sock. The isolated CLI directory is /root/exam. Use [start.sh](../../database/exam/start.sh) inside this distribution after a reboot. Bootstrapping [exam_platform.py](../../database/exam/exam_platform.py) with --install requires a blank local public schema. Subsequent runs omit --install. The script refuses a different engine or working directory and calls localhost only. It creates fresh synthetic cohorts on each run. Never use this as a production seed. Use python database/test.py for the disposable PostgreSQL suite and python database/package.py for the review archive. No complete project reset is required.
