# Main d'Or hosted delivery | 31 December 2026

Project cizvigmaxcycxqfdrcoi passed the deployment gates. Key custody was confirmed. The [independent recovery rehearsal](cloud-recovery.md) covers the state before demo changes. The final comparison matched all 44 data sets and ten metadata exports. The authenticated CLI applied only the following reviewed versions, confirmed in remote history.

| Version | Change |
|---|---|
| 20261228000001 | Integrity and ownership |
| 20261228000002 | Profile name and order cancellation |
| 20261228000003 | Media and private avatars |

The three new artisan accounts were verified before mapping shops 12, 13 and 14. Seven private catalogue objects replaced external URLs. The guarded correction committed atomically. All five incompatibility counts were zero before migration. Checks preserved all original account roles including the administrator, four categories, four products, shop IDs and stock. See deployed/ for the post-release metadata. MCP remained read-only.

## Acceptance

Anonymous reads returned four products. Seven signed downloads matched source hashes. The hosted Flutter guest test loaded product details and downloaded an image. A separate synthetic buyer tested rename, private avatar, address editing, checkout, cancellation and notification updates. Another user could not sign the avatar. Stock fell by one and returned to baseline. Duplicate cancellation was rejected. The buyer, avatar, address, cancelled order and associated test history remain intentionally. Access material stays encrypted outside Git.

Delivery, review, artisan catalogue changes and deactivation were exercised in isolated Supabase staging. They were not repeated against the hosted catalogue. No real deliveries or payment requests were made. Payment on delivery and one order per boutique remain unchanged.

Flutter passed 88 backend tests and 92 combined tests including the backend cases. The combined suite preserves the separate frontend entry point. Static analysis of the changed session integration and gate tests passed. See [API integration](../api/hosted.md). The existing models and feature Cubits are reused. This release does not add new frontend screens.

## Recovery and publication

Before recovery, freeze writes, capture current state and reconcile new orders and objects. Restore the verified pre-change snapshot to a separate compatible target and verify managed triggers, policies, identities, roles, data and Storage before any cutover. A SQL rollback alone cannot recover mappings, URLs, new Auth identities or object contents. The pre-change copy excludes the new fixtures and uploaded media. Do not rerun regularization, push this migration set again, or reset production.

For frontend merge instructions and incomplete requirements, see the [handoff](../api/hosted.md#frontend-handoff-and-remaining-requirements). The three audit copies and private recovery materials are excluded from publication.
