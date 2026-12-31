# API endpoint reference

**Hosted release, 31 December 2026.** Follow the [current contract and integration guide](hosted.md) for session gates, RPCs, private media and live test coverage. Older availability notes below describe earlier snapshots.


## December 2026 contract status

This update supersedes older provisioning assumptions below. The revised PDF was unavailable. The teammate reports first-add cart creation with unchanged RPCs, immediate single-role client conversion via `devenir_artisan()` with an empty cart and no active orders, retained history and separate admin boutique approval. Confirm the definition, response, execution grants, history access and business checks before enabling conversion. No new operation was added to the executable collection.

The reported private buckets are `images-produits` and `images-boutiques`. Store relative paths, sign for display and validate JPEG, PNG or WebP up to 5,242,880 bytes. Confirm anonymous signing on an approved fixture, owner paths, binding permissions and cleanup before enabling writes. Address, boutique, product, price, stock, activation and notification updates remain conditional on effective grants. Verify inactive-product RLS, profile UPDATE and sensitive columns separately. Client cancellation, review and product deletion remain unsupported.


All paths are relative to the selected Supabase project URL. `anon` sends only the project `apikey`; the other roles send a user JWT in `Authorization: Bearer …` as well. JSON bodies use `Content-Type: application/json`. PostgREST requests select rows through the caller’s grants and RLS. The Flutter service mapping is in [Frontend integration](frontend-integration.md). Review the [error guide](README.md#error-handling) for non-success statuses.

`{{…}}` denotes a local Postman input. Integer IDs and quantities in JSON bodies are sent as numbers. `return=representation` requests a row array after the mutation. A missing or invisible filtered resource yields `200 []` in the array form.

## Authentication

### auth-signup

`POST /auth/v1/signup` · Caller `anon` · Run mode `isolated`

Creates a dedicated email account. Trigger stores nom and assigns client.

```json
{
  "email": "{{signup_email}}",
  "password": "{{signup_password}}",
  "data": {
    "nom": "{{signup_name}}"
  }
}
```

Expected response `200`. Auth user or session depending on email confirmation.

### auth-login-client

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Signs in one dedicated account and captures its tokens in local environment values.

Query

- `grant_type=password`

```json
{
  "email": "{{client_email}}",
  "password": "{{client_password}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-refresh-client

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Rotates the refresh token for this account. Use one runner per session.

Query

- `grant_type=refresh_token`

```json
{
  "refresh_token": "{{client_refresh_token}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-login-artisan

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Signs in one dedicated account and captures its tokens in local environment values.

Query

- `grant_type=password`

```json
{
  "email": "{{artisan_email}}",
  "password": "{{artisan_password}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-refresh-artisan

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Rotates the refresh token for this account. Use one runner per session.

Query

- `grant_type=refresh_token`

```json
{
  "refresh_token": "{{artisan_refresh_token}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-login-admin

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Signs in one dedicated account and captures its tokens in local environment values.

Query

- `grant_type=password`

```json
{
  "email": "{{admin_email}}",
  "password": "{{admin_password}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-refresh-admin

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Rotates the refresh token for this account. Use one runner per session.

Query

- `grant_type=refresh_token`

```json
{
  "refresh_token": "{{admin_refresh_token}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-login-other_client

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Signs in one dedicated account and captures its tokens in local environment values.

Query

- `grant_type=password`

```json
{
  "email": "{{other_client_email}}",
  "password": "{{other_client_password}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-refresh-other_client

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Rotates the refresh token for this account. Use one runner per session.

Query

- `grant_type=refresh_token`

```json
{
  "refresh_token": "{{other_client_refresh_token}}"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-invalid-login

`POST /auth/v1/token` · Caller `anon` · Run mode `auth`

Dedicated client account with a known incorrect password. Avoid repeated attempts.

Query

- `grant_type=password`

```json
{
  "email": "{{client_email}}",
  "password": "{{wrong_password}}"
}
```

Expected response `400`. Auth error object with code `invalid_credentials`.

### auth-current-session

`GET /auth/v1/user` · Caller `client` · Run mode `read`

Verifies the client JWT and returns Auth user information. Marketplace role is in profile.

Expected response `200`. Auth user object with id.

### auth-logout

`POST /auth/v1/logout` · Caller `client` · Run mode `auth`

Revokes refresh for the current session. The existing access JWT may remain valid until expiry.

Query

- `scope=local`

Expected response `204`. No response body.

### auth-recover

`POST /auth/v1/recover` · Caller `anon` · Run mode `isolated`

Requests a recovery email to the dedicated account. Requires configured mail and allowlisted redirect.

Query

- `redirect_to={{recovery_redirect_url}}`

```json
{
  "email": "{{recovery_email}}"
}
```

Expected response `200`. JSON object.

### auth-verify-recovery

`POST /auth/v1/verify` · Caller `anon` · Run mode `isolated`

Exchanges a recovery token hash from the configured email flow for a recovery session.

```json
{
  "token_hash": "{{recovery_token_hash}}",
  "type": "recovery"
}
```

Expected response `200`. Auth session with access_token, refresh_token, expires_in and user.

### auth-update-password

`PUT /auth/v1/user` · Caller `recovery` · Run mode `isolated`

Changes the test account password with a recovery session. A project requiring reauthentication may also require nonce.

```json
{
  "password": "{{new_password}}"
}
```

Expected response `200`. Auth user object with id.

## Profiles

### profile-client

`GET /rest/v1/profile` · Caller `client` · Run mode `read`

Reads the signed-in account profile and verifies the expected marketplace role.

Query

- `select=id,nom,role,created_at`
- `id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `profile`.

### profile-artisan

`GET /rest/v1/profile` · Caller `artisan` · Run mode `read`

Reads the signed-in account profile and verifies the expected marketplace role.

Query

- `select=id,nom,role,created_at`
- `id=eq.{{artisan_user_id}}`

Expected response `200`. JSON array of rows from `profile`.

### profile-admin

`GET /rest/v1/profile` · Caller `admin` · Run mode `read`

Reads the signed-in account profile and verifies the expected marketplace role.

Query

- `select=id,nom,role,created_at`
- `id=eq.{{admin_user_id}}`

Expected response `200`. JSON array of rows from `profile`.

## Catalogue

### catalogue-categories

`GET /rest/v1/categorie` · Caller `anon` · Run mode `public`

Lists categories sorted by name with ID as tie-breaker.

Query

- `select=*`
- `order=nom.asc,id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `categorie`.

### catalogue-boutiques

`GET /rest/v1/boutique` · Caller `anon` · Run mode `public`

Lists approved boutiques.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `statut=eq.approuvee`

Expected response `200`. JSON array of rows from `boutique`.

### catalogue-boutique-detail

`GET /rest/v1/boutique` · Caller `anon` · Run mode `public`

Looks up one approved boutique. Missing or hidden rows return an empty array.

Query

- `select=*`
- `id=eq.{{boutique_id}}`
- `statut=eq.approuvee`

Expected response `200`. JSON array of rows from `boutique`.

### catalogue-boutique-search

`GET /rest/v1/boutique` · Caller `anon` · Run mode `public`

Performs a case-insensitive literal substring search on boutique name.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `statut=eq.approuvee`
- `nom=ilike.{{keyword_contains}}`

Expected response `200`. JSON array of rows from `boutique`.

### catalogue-products

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Lists active products from approved boutiques.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-product-detail

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Looks up an active product and returns its approved boutique.

Query

- `select=*,boutique!inner(*)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=1`
- `id=eq.{{product_id}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-boutique-products

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Lists active products for one approved boutique.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`
- `boutique_id=eq.{{boutique_id}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-product-search

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Performs a case-insensitive literal substring search on product name.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`
- `nom=ilike.{{keyword_contains}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-category-filter

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Matches one category FK.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`
- `categorie_id=eq.{{category_id}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-price-filter

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Matches inclusive price bounds and uses ID to break equal-price ties.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=prix.asc,id.asc`
- `limit=20`
- `and=(prix.gte.{{min_price}},prix.lte.{{max_price}})`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-city-filter

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Matches the full boutique city case-insensitively after trimming and escaping.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`
- `boutique.ville=ilike.{{city_exact}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-combined

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Combines keyword, category, price and exact city before pagination.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`
- `and=(prix.gte.{{min_price}},prix.lte.{{max_price}})`
- `categorie_id=eq.{{category_id}}`
- `boutique.ville=ilike.{{city_exact}}`
- `nom=ilike.{{keyword_contains}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-page-one

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Fetches two display rows plus one lookahead row. Captures cursor only if more rows exist.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=3`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-page-two

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Uses id greater than the last displayed ID. Requires page one in the same run or an explicit local cursor.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=3`
- `id=gt.{{catalogue_cursor}}`

Expected response `200`. JSON array of rows from `produit`.

### catalogue-empty

`GET /rest/v1/produit` · Caller `anon` · Run mode `public`

Checks a logically empty result using mutually exclusive stock predicates.

Query

- `select=*,boutique!inner(id,nom,ville,statut)`
- `actif=eq.true`
- `boutique.statut=eq.approuvee`
- `order=id.asc`
- `limit=20`
- `and=(stock.lt.0,stock.gte.0)`

Expected response `200`. JSON array of rows from `produit`.

## Addresses

### addresses-list

`GET /rest/v1/adresse` · Caller `client` · Run mode `read`

Lists addresses owned by the current client.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `client_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `adresse`.

### addresses-own

`GET /rest/v1/adresse` · Caller `client` · Run mode `read`

Checks that the supplied address is visible to and owned by the current client.

Query

- `select=*`
- `id=eq.{{address_id}}`
- `client_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `adresse`.

### addresses-create

`POST /rest/v1/adresse` · Caller `client` · Run mode `isolated`

Creates an address. INSERT policy requires client ownership and the client role.

Header `Prefer: return=representation`.

```json
{
  "client_id": "{{client_user_id}}",
  "libelle": "API test",
  "nom_destinataire": "Test Recipient",
  "rue": "1 Test Street",
  "ville": "Fes",
  "code_postal": null,
  "pays": "Maroc",
  "telephone": "0600000000"
}
```

Expected response `201`. JSON array of rows from `adresse`.

### addresses-update

`PATCH /rest/v1/adresse` · Caller `client` · Run mode `isolated`

Snapshot has an own-row UPDATE policy but no table UPDATE grant. Requires column grant verification before execution.

Query

- `id=eq.{{address_id}}`
- `client_id=eq.{{client_user_id}}`

Header `Prefer: return=representation`.

```json
{
  "libelle": "API test updated"
}
```

Expected response `200`. JSON array of rows from `adresse`. Confirm column grants before enabling this request.

### addresses-delete

`DELETE /rest/v1/adresse` · Caller `client` · Run mode `isolated`

Deletes a dedicated unreferenced address through its ownership policy.

Query

- `id=eq.{{address_id}}`
- `client_id=eq.{{client_user_id}}`

Header `Prefer: return=representation`.

Expected response `200`. JSON array of rows from `adresse`.

## Shopping Cart

### cart-current

`GET /rest/v1/panier` · Caller `client` · Run mode `read`

Loads at most one persistent cart. An empty array means the cart is missing.

Query

- `select=*`
- `client_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `panier`.

### cart-lines

`GET /rest/v1/ligne_panier` · Caller `client` · Run mode `read`

Loads lines with current product price and stock where visible. A null embed means unavailable. Display totals use current prices only.

Query

- `select=*,produit(id,nom,prix,stock,actif)`
- `panier_id=eq.{{cart_id}}`
- `order=id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `ligne_panier`.

### cart-add

`POST /rest/v1/rpc/ajouter_au_panier` · Caller `client` · Run mode `isolated`

Adds to the existing quantity after checking active product, approved boutique and stock. First-add cart creation is reported but unverified. Older deployments may reject a missing cart.

```json
{
  "p_produit_id": "{{product_id}}",
  "p_quantite": "{{quantity}}"
}
```

Expected response `204`. No response body.

### cart-set-quantity

`POST /rest/v1/rpc/modifier_quantite_panier` · Caller `client` · Run mode `isolated`

Sets a positive quantity for an existing own cart line and validates stock.

```json
{
  "p_produit_id": "{{product_id}}",
  "p_quantite": "{{quantity}}"
}
```

Expected response `204`. No response body.

### cart-remove

`POST /rest/v1/rpc/supprimer_du_panier` · Caller `client` · Run mode `isolated`

Removes a product line from the current client cart.

```json
{
  "p_produit_id": "{{product_id}}"
}
```

Expected response `204`. No response body.

## Orders

### order-checkout

`POST /rest/v1/rpc/valider_panier` · Caller `client` · Run mode `isolated`

Creates one order per boutique atomically from the client cart and owned address. Server locks rows, snapshots delivery and line data, reduces stock and clears items. Cash on delivery.

```json
{
  "p_adresse_id": "{{address_id}}"
}
```

Expected response `204`. No response body.

### orders-client-list

`GET /rest/v1/commande` · Caller `client` · Run mode `read`

Reads own order history and tracking status.

Query

- `select=*`
- `order=created_at.desc,id.desc`
- `limit=20`
- `client_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `commande`.

### orders-client-detail

`GET /rest/v1/commande` · Caller `client` · Run mode `read`

Reads one own order and its delivery address snapshot.

Query

- `select=*`
- `id=eq.{{order_id}}`
- `client_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `commande`.

### orders-client-lines

`GET /rest/v1/ligne_commande` · Caller `client` · Run mode `read`

Reads order items with snapshotted names, unit prices and quantities. RLS checks parent order.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `commande_id=eq.{{order_id}}`

Expected response `200`. JSON array of rows from `ligne_commande`.

### orders-checkout-fixture

`GET /rest/v1/commande` · Caller `client` · Run mode `isolated`

Verify checkout against fixture order IDs entered after an authorized history read. Expects one row per expected distinct boutique and saved delivery snapshot.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `id=in.({{checkout_order_ids}})`
- `client_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `commande`.

### orders-cancel-fixture

`GET /rest/v1/commande` · Caller `artisan` · Run mode `isolated`

Checks that the owning artisan cancellation RPC stored annulee for the selected fixture.

Query

- `select=*`
- `id=eq.{{cancel_order_id}}`
- `boutique_id=eq.{{artisan_boutique_id}}`

Expected response `200`. JSON array of rows from `commande`.

### cart-after-checkout

`GET /rest/v1/ligne_panier` · Caller `client` · Run mode `isolated`

Verifies checkout cleared the known persistent cart lines while retaining the cart.

Query

- `select=*`
- `panier_id=eq.{{cart_id}}`

Expected response `200`. JSON array of rows from `ligne_panier`.

## Artisan

### artisan-boutique

`GET /rest/v1/boutique` · Caller `artisan` · Run mode `read`

Reads the artisan own boutique and its approval state.

Query

- `select=*`
- `artisan_id=eq.{{artisan_user_id}}`

Expected response `200`. JSON array of rows from `boutique`.

### artisan-boutique-create

`POST /rest/v1/boutique` · Caller `artisan` · Run mode `isolated`

Creates an en_attente request. A unique artisan_id enforces one boutique per artisan.

Header `Prefer: return=representation`.

```json
{
  "artisan_id": "{{artisan_user_id}}",
  "nom": "{{new_boutique_name}}",
  "ville": "Fes",
  "statut": "en_attente"
}
```

Expected response `201`. JSON array of rows from `boutique`.

### artisan-boutique-update

`PATCH /rest/v1/boutique` · Caller `artisan` · Run mode `isolated`

Updates approved descriptive fields for the owner. App integration requires a verified column allowlist that excludes statut and artisan_id.

Query

- `id=eq.{{artisan_boutique_id}}`
- `artisan_id=eq.{{artisan_user_id}}`

Header `Prefer: return=representation`.

```json
{
  "description": "Temporary API fixture description"
}
```

Expected response `200`. JSON array of rows from `boutique`. Confirm column grants before enabling this request.

### artisan-products

`GET /rest/v1/produit` · Caller `artisan` · Run mode `read`

Reads the artisan own products including inactive rows where RLS permits.

Query

- `select=*,boutique!inner(artisan_id)`
- `order=id.asc`
- `limit=20`
- `boutique_id=eq.{{artisan_boutique_id}}`
- `boutique.artisan_id=eq.{{artisan_user_id}}`

Expected response `200`. JSON array of rows from `produit`.

### artisan-product-create

`POST /rest/v1/produit` · Caller `artisan` · Run mode `isolated`

Creates a product under the artisan own approved boutique. Positive price and non-negative stock are database constraints.

Header `Prefer: return=representation`.

```json
{
  "boutique_id": "{{artisan_boutique_id}}",
  "categorie_id": "{{category_id}}",
  "nom": "API fixture product",
  "prix": 10,
  "stock": 2
}
```

Expected response `201`. JSON array of rows from `produit`.

### artisan-product-update

`PATCH /rest/v1/produit` · Caller `artisan` · Run mode `isolated`

Updates a product in the artisan own approved boutique. Policy exists, but effective UPDATE column grants must be verified.

Query

- `id=eq.{{artisan_product_id}}`
- `boutique_id=eq.{{artisan_boutique_id}}`

Header `Prefer: return=representation`.

```json
{
  "nom": "API fixture product updated",
  "prix": 11.5
}
```

Expected response `200`. JSON array of rows from `produit`. Confirm column grants before enabling this request.

### artisan-orders

`GET /rest/v1/commande` · Caller `artisan` · Run mode `read`

Lists received orders for the artisan own boutique.

Query

- `select=*`
- `order=created_at.desc,id.desc`
- `limit=20`
- `boutique_id=eq.{{artisan_boutique_id}}`

Expected response `200`. JSON array of rows from `commande`.

### artisan-order-detail

`GET /rest/v1/commande` · Caller `artisan` · Run mode `read`

Reads a received order for the artisan own boutique.

Query

- `select=*`
- `id=eq.{{artisan_order_id}}`
- `boutique_id=eq.{{artisan_boutique_id}}`

Expected response `200`. JSON array of rows from `commande`.

### artisan-order-lines

`GET /rest/v1/ligne_commande` · Caller `artisan` · Run mode `read`

Reads snapshotted order items through the owning boutique policy.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `commande_id=eq.{{artisan_order_id}}`

Expected response `200`. JSON array of rows from `ligne_commande`.

### artisan-order-transition

`POST /rest/v1/rpc/changer_statut_commande` · Caller `artisan` · Run mode `isolated`

Applies a documented transition to an own boutique order. Only fixture orders may be used.

```json
{
  "p_commande_id": "{{artisan_order_id}}",
  "p_nouveau_statut": "{{next_order_status}}"
}
```

Expected response `204`. No response body.

### artisan-order-cancel

`POST /rest/v1/rpc/changer_statut_commande` · Caller `artisan` · Run mode `isolated`

Cancels an eligible own boutique order. Database trigger restores stock. This is separate from unsupported buyer cancellation.

```json
{
  "p_commande_id": "{{cancel_order_id}}",
  "p_nouveau_statut": "annulee"
}
```

Expected response `204`. No response body.

### artisan-stock-fixture

`GET /rest/v1/produit` · Caller `artisan` · Run mode `isolated`

Compares known stock after a specific checkout or cancellation with the expected fixture stock.

Query

- `select=*`
- `id=eq.{{stock_product_id}}`
- `boutique_id=eq.{{artisan_boutique_id}}`

Expected response `200`. JSON array of rows from `produit`.

### artisan-low-stock

`GET /rest/v1/produit` · Caller `artisan` · Run mode `read`

Reads active low-stock products from the own boutique. Threshold is a dashboard display parameter.

Query

- `select=*,boutique!inner(artisan_id)`
- `order=stock.asc,id.asc`
- `limit=20`
- `boutique_id=eq.{{artisan_boutique_id}}`
- `boutique.artisan_id=eq.{{artisan_user_id}}`
- `actif=eq.true`
- `stock=lte.{{low_stock_threshold}}`

Expected response `200`. JSON array of rows from `produit`.

### artisan-delivered-revenue-input

`GET /rest/v1/commande` · Caller `artisan` · Run mode `read`

Reads one bounded page of delivered orders as revenue inputs. No authoritative aggregate is deployed.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `boutique_id=eq.{{artisan_boutique_id}}`
- `statut=eq.livree`

Expected response `200`. JSON array of rows from `commande`.

### artisan-order-count

`GET /rest/v1/commande` · Caller `artisan` · Run mode `read`

Returns full scoped order count in Content-Range with only one response row requested.

Query

- `select=id`
- `boutique_id=eq.{{artisan_boutique_id}}`
- `limit=1`
- `order=id.asc`

Header `Prefer: count=exact`.

Expected response `200 / 206`. JSON array with up to one ID and exact total in Content-Range.

## Administration

### admin-pending

`GET /rest/v1/boutique` · Caller `admin` · Run mode `read`

Lists pending boutique requests under admin policy.

Query

- `select=*`
- `order=id.asc`
- `limit=20`
- `statut=eq.en_attente`

Expected response `200`. JSON array of rows from `boutique`.

### admin-read-boutique

`GET /rest/v1/boutique` · Caller `admin` · Run mode `read`

Lists rows visible under the documented admin supervision policy.

Query

- `select=*`
- `order=id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `boutique`.

### admin-read-produit

`GET /rest/v1/produit` · Caller `admin` · Run mode `read`

Lists rows visible under the documented admin supervision policy.

Query

- `select=*`
- `order=id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `produit`.

### admin-read-commande

`GET /rest/v1/commande` · Caller `admin` · Run mode `read`

Lists rows visible under the documented admin supervision policy.

Query

- `select=*`
- `order=id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `commande`.

### admin-read-ligne_commande

`GET /rest/v1/ligne_commande` · Caller `admin` · Run mode `read`

Lists rows visible under the documented admin supervision policy.

Query

- `select=*`
- `order=id.asc`
- `limit=20`

Expected response `200`. JSON array of rows from `ligne_commande`.

### admin-approve

`POST /rest/v1/rpc/traiter_boutique` · Caller `admin` · Run mode `isolated`

Transitions a dedicated pending fixture boutique once. Uses a separate fixture for each decision.

```json
{
  "p_boutique_id": "{{approve_boutique_id}}",
  "p_statut": "approuvee"
}
```

Expected response `204`. No response body.

### admin-refuse

`POST /rest/v1/rpc/traiter_boutique` · Caller `admin` · Run mode `isolated`

Transitions a dedicated pending fixture boutique once. Uses a separate fixture for each decision.

```json
{
  "p_boutique_id": "{{refuse_boutique_id}}",
  "p_statut": "refusee"
}
```

Expected response `204`. No response body.

### admin-order-transition

`POST /rest/v1/rpc/changer_statut_commande` · Caller `admin` · Run mode `isolated`

Applies the same authorized transition rules to a dedicated order fixture.

```json
{
  "p_commande_id": "{{admin_order_id}}",
  "p_nouveau_statut": "{{next_order_status}}"
}
```

Expected response `204`. No response body.

## Storage

The current project has no confirmed Storage API endpoints for images. See [Database dependencies](database-dependencies.md#storage-and-images) for the proposed upload and cleanup contract. Existing absolute URLs are read as part of catalogue row responses.

## Reviews

### reviews-list

`GET /rest/v1/avis` · Caller `anon` · Run mode `public`

Reads public reviews for one product ID. The export has a public review policy independent of product visibility.

Query

- `select=*`
- `order=created_at.desc,id.desc`
- `limit=20`
- `produit_id=eq.{{product_id}}`

Expected response `200`. JSON array of rows from `avis`.

### reviews-eligibility

`POST /rest/v1/rpc/client_a_achete_produit` · Caller `client` · Run mode `read`

Read-only STABLE RPC. Checks whether the current client has a delivered purchase for this product.

```json
{
  "p_client_id": "{{client_user_id}}",
  "p_produit_id": "{{product_id}}"
}
```

Expected response `200`. JSON boolean.

### reviews-create

`POST /rest/v1/avis` · Caller `client` · Run mode `isolated`

Creates one eligible review per client and product. Notes must be integers from one through five.

Header `Prefer: return=representation`.

```json
{
  "client_id": "{{client_user_id}}",
  "produit_id": "{{review_product_id}}",
  "note": 5,
  "commentaire": "Dedicated API fixture"
}
```

Expected response `201`. JSON array of rows from `avis`.

## Notifications

### notifications-all

`GET /rest/v1/notification` · Caller `client` · Run mode `read`

Reads own notifications using the authenticated user ID. The same endpoint applies to artisans and admins.

Query

- `select=*`
- `order=created_at.desc,id.desc`
- `limit=20`
- `utilisateur_id=eq.{{client_user_id}}`

Expected response `200`. JSON array of rows from `notification`.

### notifications-unread

`GET /rest/v1/notification` · Caller `client` · Run mode `read`

Reads own notifications using the authenticated user ID. The same endpoint applies to artisans and admins.

Query

- `select=*`
- `order=created_at.desc,id.desc`
- `limit=20`
- `utilisateur_id=eq.{{client_user_id}}`
- `est_lue=eq.false`

Expected response `200`. JSON array of rows from `notification`.

### notifications-mark-read

`PATCH /rest/v1/notification` · Caller `client` · Run mode `isolated`

Updates only est_lue on an owned notification. Verify effective column grants before enabling.

Query

- `id=eq.{{notification_id}}`
- `utilisateur_id=eq.{{client_user_id}}`

Header `Prefer: return=representation`.

```json
{
  "est_lue": true
}
```

Expected response `200`. JSON array of rows from `notification`. Confirm column grants before enabling this request.

### notifications-unread-count

`GET /rest/v1/notification` · Caller `client` · Run mode `read`

`NotificationService.unreadCount()` uses this query for the signed-in user. The same ownership policy applies to all authenticated marketplace roles.

- `select=id`
- `utilisateur_id=eq.{{client_user_id}}`
- `est_lue=eq.false`
- `limit=1`
- Header `Prefer: count=exact`

Expected `200` or `206`, a JSON array containing up to one ID, and an exact unread total in the final component of `Content-Range`.

## Security Tests

### security-anon-inactive-product

`GET /rest/v1/produit` · Caller `anon` · Run mode `security-read`

Desired production rule. An inactive fixture in an approved boutique should be invisible to a generic public REST read. Exported policy currently lacks actif.

Query

- `select=id`
- `id=eq.{{inactive_product_id}}`

Expected response `200`. JSON array of rows.

### security-anon-pending-boutique

`GET /rest/v1/boutique` · Caller `anon` · Run mode `security-read`

An existing non-approved boutique should be invisible to anonymous callers.

Query

- `select=id`
- `id=eq.{{hidden_boutique_id}}`

Expected response `200`. JSON array of rows.

### security-anon-rpc

`POST /rest/v1/rpc/client_a_achete_produit` · Caller `anon` · Run mode `security-read`

Anonymous callers lack EXECUTE on this read-only RPC.

```json
{
  "p_client_id": "{{client_user_id}}",
  "p_produit_id": "{{product_id}}"
}
```

Expected response `401 / 403`. PostgREST error with code and message with code `42501`.

### security-unauthenticated-user

`GET /auth/v1/user` · Caller `anon` · Run mode `security-read`

Auth user endpoint rejects an absent bearer token.

Expected response `401 / 403`. Auth error object.

### security-owner-adresse

`GET /rest/v1/adresse` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_address_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-adresse

`GET /rest/v1/adresse` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_address_id}}`

Expected response `200`. JSON array of rows.

### security-owner-panier

`GET /rest/v1/panier` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_cart_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-panier

`GET /rest/v1/panier` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_cart_id}}`

Expected response `200`. JSON array of rows.

### security-owner-ligne_panier

`GET /rest/v1/ligne_panier` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_cart_line_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-ligne_panier

`GET /rest/v1/ligne_panier` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_cart_line_id}}`

Expected response `200`. JSON array of rows.

### security-owner-commande

`GET /rest/v1/commande` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_order_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-commande

`GET /rest/v1/commande` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_order_id}}`

Expected response `200`. JSON array of rows.

### security-owner-ligne_commande

`GET /rest/v1/ligne_commande` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_order_line_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-ligne_commande

`GET /rest/v1/ligne_commande` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_order_line_id}}`

Expected response `200`. JSON array of rows.

### security-owner-notification

`GET /rest/v1/notification` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_notification_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-notification

`GET /rest/v1/notification` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_notification_id}}`

Expected response `200`. JSON array of rows.

### security-owner-profile

`GET /rest/v1/profile` · Caller `client` · Run mode `security-read`

Checks cross-user RLS isolation without an application ownership filter. Verify fixture existence as its owner before running.

Query

- `select=id`
- `id=eq.{{other_client_user_id}}`

Expected response `200`. JSON array of rows.

### security-owner-control-profile

`GET /rest/v1/profile` · Caller `other_client` · Run mode `security-read`

Proves the exact cross-user fixture exists and is readable by its owner, avoiding vacuous negative results.

Query

- `select=id`
- `id=eq.{{other_client_user_id}}`

Expected response `200`. JSON array of rows.

### security-review-other-client

`POST /rest/v1/rpc/client_a_achete_produit` · Caller `client` · Run mode `security-read`

Checking another client must return false even if the fixture buyer has a delivered purchase.

```json
{
  "p_client_id": "{{other_client_user_id}}",
  "p_produit_id": "{{product_id}}"
}
```

Expected response `200`. JSON boolean.

### security-direct-profile-role

`PATCH /rest/v1/profile` · Caller `client` · Run mode `isolated`

Client cannot modify their marketplace role.

Query

- `id=eq.{{client_user_id}}`

Header `Prefer: return=representation`.

```json
{
  "role": "admin"
}
```

Expected response `200 / 403`. Permission error or an empty row array.

### security-direct-order-status

`PATCH /rest/v1/commande` · Caller `client` · Run mode `isolated`

Client cannot write status directly.

Query

- `id=eq.{{order_id}}`

Header `Prefer: return=representation`.

```json
{
  "statut": "livree"
}
```

Expected response `200 / 403`. Permission error or an empty row array.

### security-direct-foreign-stock

`PATCH /rest/v1/produit` · Caller `client` · Run mode `isolated`

Client cannot change a product stock value.

Query

- `id=eq.{{product_id}}`

Header `Prefer: return=representation`.

```json
{
  "stock": 1
}
```

Expected response `200 / 403`. Permission error or an empty row array.

### security-direct-boutique-status

`PATCH /rest/v1/boutique` · Caller `artisan` · Run mode `isolated`

Owning artisan cannot self-approve a pending boutique. Desired property depends on restricted column grants.

Query

- `id=eq.{{pending_artisan_boutique_id}}`

Header `Prefer: return=representation`.

```json
{
  "statut": "approuvee"
}
```

Expected response `200 / 403`. Permission error or an empty row array.

### security-rpc-approve

`POST /rest/v1/rpc/traiter_boutique` · Caller `client` · Run mode `isolated`

A client cannot approve an existing pending boutique.

```json
{
  "p_boutique_id": "{{hidden_boutique_id}}",
  "p_statut": "approuvee"
}
```

Expected response `400 / 403`. PostgREST error with code and message with code `P0001`.

### security-rpc-status

`POST /rest/v1/rpc/changer_statut_commande` · Caller `client` · Run mode `isolated`

Buyer cannot change the state of their own order.

```json
{
  "p_commande_id": "{{order_id}}",
  "p_nouveau_statut": "confirmee"
}
```

Expected response `400 / 403`. PostgREST error with code and message with code `P0001`.

### security-rpc-transition

`POST /rest/v1/rpc/changer_statut_commande` · Caller `artisan` · Run mode `isolated`

Owning artisan cannot jump from en_attente to livree.

```json
{
  "p_commande_id": "{{fresh_artisan_order_id}}",
  "p_nouveau_statut": "livree"
}
```

Expected response `400 / 403`. PostgREST error with code and message with code `P0001`.

### security-rpc-quantity

`POST /rest/v1/rpc/ajouter_au_panier` · Caller `client` · Run mode `isolated`

A zero quantity is rejected before a cart mutation.

```json
{
  "p_produit_id": "{{product_id}}",
  "p_quantite": 0
}
```

Expected response `400 / 403`. PostgREST error with code and message with code `P0001`.

### security-rpc-stock

`POST /rest/v1/rpc/ajouter_au_panier` · Caller `client` · Run mode `isolated`

An existing cart and active approved fixture product with stock below the quantity must reject the add.

```json
{
  "p_produit_id": "{{limited_stock_product_id}}",
  "p_quantite": "{{overstock_quantity}}"
}
```

Expected response `400 / 403`. PostgREST error with code and message with code `P0001`.

### security-rpc-address

`POST /rest/v1/rpc/valider_panier` · Caller `client` · Run mode `isolated`

A populated own cart cannot check out using another client address.

```json
{
  "p_adresse_id": "{{other_address_id}}"
}
```

Expected response `400 / 403`. PostgREST error with code and message with code `P0001`.

### security-review-duplicate

`POST /rest/v1/avis` · Caller `client` · Run mode `isolated`

Existing delivered purchase and existing review must fail the unique client/product constraint.

```json
{
  "client_id": "{{client_user_id}}",
  "produit_id": "{{duplicate_review_product_id}}",
  "note": 4
}
```

Expected response `409`. PostgREST error with code and message with code `23505`.

### security-review-ineligible

`POST /rest/v1/avis` · Caller `client` · Run mode `isolated`

A client without a delivered purchase must fail the insert policy.

```json
{
  "client_id": "{{client_user_id}}",
  "produit_id": "{{unpurchased_product_id}}",
  "note": 4
}
```

Expected response `403`. PostgREST error with code and message with code `42501`.

### security-boutique-duplicate

`POST /rest/v1/boutique` · Caller `artisan` · Run mode `isolated`

A fixture artisan with an existing boutique cannot submit a second request.

```json
{
  "artisan_id": "{{artisan_user_id}}",
  "nom": "Second fixture boutique",
  "ville": "Fes",
  "statut": "en_attente"
}
```

Expected response `409`. PostgREST error with code and message with code `23505`.

## RPC function contracts

The seven exported application functions require authenticated `EXECUTE`. PostgREST arguments must use the exact names below. Server-side role and ownership checks apply in addition to `EXECUTE`.

| RPC | Body fields | Caller and effect | Result |
|---|---|---|---|
| `ajouter_au_panier` | `p_produit_id` bigint, `p_quantite` integer | Client, active product in approved boutique, sufficient stock | `204` |
| `modifier_quantite_panier` | `p_produit_id` bigint, `p_quantite` integer | Client with that cart line, positive quantity within current stock | `204` |
| `supprimer_du_panier` | `p_produit_id` bigint | Client removes an own cart line | `204` |
| `valider_panier` | `p_adresse_id` bigint | Client with a non-empty own cart and own address. Creates one order per boutique atomically | `204` |
| `changer_statut_commande` | `p_commande_id` bigint, `p_nouveau_statut` text | Admin or owning artisan, allowed status transition only | `204` |
| `traiter_boutique` | `p_boutique_id` bigint, `p_statut` text | Admin changes a pending boutique to `approuvee` or `refusee` | `204` |
| `client_a_achete_produit` | `p_client_id` UUID, `p_produit_id` bigint | Authenticated caller checking its own delivered purchase | `200`, boolean |

A database trigger is an internal database mechanism. The application calls none of the exported trigger functions directly.
