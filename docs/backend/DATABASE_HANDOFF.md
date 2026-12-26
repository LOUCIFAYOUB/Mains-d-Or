# Database teammate handoff

## December 2026 contract status

This update supersedes older provisioning assumptions below. The revised PDF was unavailable. The teammate reports first-add cart creation with unchanged RPCs, immediate single-role client conversion via `devenir_artisan()` with an empty cart and no active orders, retained history and separate admin boutique approval. Confirm the definition, response, execution grants, history access and business checks before enabling conversion. No new operation was added to the executable collection.

The reported private buckets are `images-produits` and `images-boutiques`. Store relative paths, sign for display and validate JPEG, PNG or WebP up to 5,242,880 bytes. Confirm anonymous signing on an approved fixture, owner paths, binding permissions and cleanup before enabling writes. Address, boutique, product, price, stock, activation and notification updates remain conditional on effective grants. Verify inactive-product RLS, profile UPDATE and sensitive columns separately. Client cancellation, review and product deletion remain unsupported.


The local export remains the baseline. It documents a first-cart failure path and a public product policy without the active predicate. Effective column permissions, hosted Auth settings and deployed policy behavior still need confirmation.

| Priority | Confirmed from the export or pending verification | Dart impact and acceptance |
|---|---|---|
| Release | `ajouter_au_panier(p_produit_id bigint, p_quantite integer) returns void` rejects a missing cart | Initialize or lock the own cart inside this RPC. `CartService` already calls it. Test first add, concurrent first adds, and rejection without stock or cart corruption. |
| Release | Public product SELECT checks approved boutique and omits `actif` | Add active product restriction. Test a known inactive item in an approved boutique with a guest token. `ProductService` keeps its catalogue filter. Separate owner/admin reads intentionally. |
| Release | Boutique table grants and ownership policy require sensitive column verification | Verify an artisan cannot write status or ownership. Confirm descriptive fields, product edit/availability/stock fields, address edits and notification `est_lue` separately. Then enable constructor gates in `ArtisanService`, `AddressService`, or `NotificationService` only for confirmed operations. |
| High | Checkout and transitions are present in the metadata | Test `valider_panier(p_adresse_id bigint) returns void` across multiple boutiques. Test `changer_statut_commande(p_commande_id bigint, p_nouveau_statut text) returns void`, legal transitions, and stock restoration exactly once. `OrderService` uses the existing functions. |
| High | Profile update, artisan conversion and buyer cancellation have no approved write contract | Agree permitted profile fields and audited role transition. Buyer cancellation needs an owned-order operation taking an order ID with defined allowed states and idempotency. Supply exact approved RPC signature and response before extending `ProfileService` or `OrderService`. |
| High | Auth recovery configuration is unverified | Confirm mail, allowlisted redirect and nonce requirements, then test SDK recovery through `AuthService` with a dedicated account. |
| Optional | Storage, multiple images, avatars, product deletion, review edits/deletes and revenue are pending requirements or schema | Provide approved buckets, owner paths, MIME and size rules for `MarketplaceImages`; field/schema and policies for other features; and scoped aggregate inputs and return types before enabling authoritative totals. Coordinate with the frontend teammate. |

Provide the isolated schema migrations or an approved disposable project, five synthetic role accounts, and fixture definitions for buyer ownership, multiple shops, hidden products, reviews and stock transitions. Cross-account denials require positive controls proving the fixture exists for its rightful owner. The [API dependency report](../api/database-dependencies.md) has implementation proposals and exact current interfaces.

## Incorporating the next export

1. Save all eight CSVs in a separate local candidate folder. Keep the approved baseline in place until the contract review is complete. Include effective column grants and Storage/Auth decisions separately when these exports cannot express them.
2. Run `python docs/backend/compare_contracts.py <candidate-dir>` from the root. It detects column/nullability/default, constraint, RPC signature and body, grant, RLS policy and status, and trigger changes. It lists potentially affected services and named Postman requests by resource. Indirect callers and business-rule changes still need human review.
3. Resolve every changed contract with the owner. Update the matching models, service guards, tests, Postman requests, OpenAPI schema, endpoint guide, and the indicated row of the [coverage matrix](../api/security-and-coverage.md). Changes to permissions must be reviewed before flipping a Flutter gate.
4. Run the artifact validator, Postman script harness, Flutter analysis and tests with coverage, and guarded public API validation. Execute affected positive and negative tests in the disposable environment. Replace approved metadata only after review. This procedure performs no deployment.

## Guest-mode acceptance gates

| Priority | Dependency to provide and verify |
|---|---|
| Release | Publish the approved active-product public RLS change. Verify a visible active product and prove that an inactive product in an approved boutique is absent from direct public REST. App filters are not the server boundary. |
| Release | Provide the private bucket and effective `storage.objects` SELECT policy exports for `images-produits` and `images-boutiques` and the canonical object path for each product image and boutique logo/image. An anonymous signer must be limited to the exact objects linked to active products in approved boutiques or approved boutiques. Test signing both allowed fixtures and denial for inactive, unapproved and unrelated objects. A signed link remains valid until expiry, so agree a short TTL and withdrawal behavior. |
| High | Provide the approved definition and exact signature/return type of `devenir_artisan()`, EXECUTE grants, eligible starting role, preconditions, resulting profile, and failure/idempotency rules. Verify that guests and unauthorized accounts cannot convert. The frontend will ask for explicit confirmation before calling the approved RPC, refresh the profile, and expose boutique creation only after the artisan role is verified. Admin approval remains unchanged. |

The bounded live guest sample returned zero qualifying product rows and three approved boutiques with external HTTPS image references. It supplied no suitable same-project object reference for a signing probe. Anonymous signing was not established. Keep both buckets private; use the image placeholder while the verified contract is missing. [Supabase Storage access control](https://supabase.com/docs/guides/storage/security/access-control)
