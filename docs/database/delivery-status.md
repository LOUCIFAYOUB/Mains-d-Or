# Main d’Or · Technical delivery checkpoint · 31 December 2026

**Deployment complete.** See the [hosted release report](hosted-release.md). Earlier checkpoints below are historical.

**Later update** — [Google Drive recovery verification](cloud-recovery.md) supersedes the local-only backup hold below. Independent key custody still needs confirmation before any hosted change.

**Approved subject to safety checks. Production held before the first write.** This checkpoint supersedes the approval status in the [exam rehearsal](exam.md) and [original release review](release-review.md). No production acceptance results or deployed contract changes are claimed.

## Verified

- Project cizvigmaxcycxqfdrcoi. The approved transaction returned postgres with read-only execution and application ownership. The managed Storage owner is separate. The platform explicitly delegates policy management on storage.objects to postgres. The read-only MCP configuration was not changed.
- All ten live metadata comparisons passed at 13:40 UTC. The approved archive and all three migration candidates matched their checksums. No migration history exists. The three owners and seven external paths still require correction before application. One administrator, three approved shops, four products and four categories remain. Three categories are represented by those products. No dependent orders, lines, carts with items or reviews appeared. Aggregate checks do not prove individual identifier equality.
- Local regression rerun passed 87 backend and 91 combined integration tests. Changed services, repository, account model, Cubits and service tests matched the isolated copy. The previous local platform run and visitor smoke test remain staging evidence only.

## Safety hold

The CLI listed no physical backup and no PITR. The supplemental Windows user-protected snapshot was decrypted and byte-checked in memory, including the reviewed metadata, 11 public tables and both bucket definitions. Zero Storage objects were present. The seven external references are retained, but external bytes, Auth identities and database role definitions are outside this supplemental snapshot. It is user-bound and must not be published.

C: and F: both use physical disk 0. No independent writable backup destination was available. The backup utility rejected the same-disk pair before exporting. No full dump or recovery rehearsal using live data has occurred. The existing exam environment must never receive production data.

## Handoff

Provide protected primary and separate physical backup storage with operator-only permissions. Follow the [operator runbook](../../database/release/README.md). Recheck privileges on the actual migration connection, take full backups under a write freeze, verify independently and restore into a separate isolated target. Keep seven original bindings and approved files. Compare identifiers and roles privately before and after correction. Stop on any drift.

Only then create three dedicated artisans, approve the exact private mappings and run the guarded correction. Require clean post-correction preflight, reconcile the empty history and dry-run exactly the three approved candidates. Deploy in order, verify metadata and use only designated accounts for acceptance. Enable Flutter gates individually after proof. No remote changes, account creation, history initialization, commit or push occurred during this checkpoint.

The publication archive is a source overlay for review on da5c15d5e5c6d37616975319fd48907bc67f7bec. It is not a deployment command or release tag. Keep the approved migration archive unchanged and separate. Do not publish private manifests, CLI link state, Auth materials, local logs or backups.
