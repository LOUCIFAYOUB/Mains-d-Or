# Main d’Or API

**Hosted release, 31 December 2026.** Follow the [current contract and integration guide](hosted.md) for session gates, RPCs, private media and live test coverage. Older availability notes below describe earlier snapshots.


Main d’Or uses Supabase Auth for credentials and sessions, PostgREST for relational data, and seven PostgreSQL RPCs for marketplace operations. The collection uses the same publishable project key and user JWTs as an app client. A separate backend framework is unnecessary for the approved operations.

- [Endpoint reference](endpoints.md) lists each request, caller, filters, body and expected response. [OpenAPI](openapi.json) describes the supported HTTP surface and row schemas.
- [Security and coverage](security-and-coverage.md) maps roles, implemented Flutter integrations, available database operations and release blockers.
- [Frontend integration](frontend-integration.md) describes the app handoff and safe request flows.
- [Database dependencies](database-dependencies.md) contains proposed changes for database-owner review.
- [Postman collection](main-dor-api.postman_collection.json) and [environment template](main-dor-api.postman_environment.json) can be imported independently of the existing collection.

The [backend contract](../backend/BACKEND_CONTRACT.md) and its CSV exports describe the project snapshot. A policy in the export is evidence of intent. Effective grants, auth settings and deployed behavior require a test against the intended project.

## Authentication and headers

| Request | Headers |
|---|---|
| Guest read or credential-based Auth request | `apikey: <publishable key>` and `Accept: application/json` |
| Authenticated read or write | Also `Authorization: Bearer <user access JWT>` |
| JSON body | Also `Content-Type: application/json` |
| A table mutation that returns the written row | `Prefer: return=representation` |
| Scoped count | `Prefer: count=exact` and read `Content-Range` |

The project key belongs in `apikey`. Use a user JWT for the bearer header. The JWT’s Postgres role is typically `authenticated`. Main d’Or reads `profile.role` for the marketplace role `client`, `artisan` or `admin`. Supabase RLS and RPC checks enforce authorization. [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys) · [Supabase Auth REST contract](https://github.com/supabase/auth/blob/master/openapi.yaml)

1. Signup sends email, password and `data.nom`. The database trigger creates the profile with `client`. Follow the email confirmation link when required.
2. Password login and refresh both use `POST /auth/v1/token` with the corresponding `grant_type`. Store the returned refresh token after each successful rotation. Flutter already delegates session storage and refresh to the SDK.
3. `GET /auth/v1/user` verifies the current access JWT. Local logout revokes the current refresh session. A previously issued access JWT may remain valid until expiry.
4. Password recovery starts with `POST /auth/v1/recover?redirect_to=…`. The collection shows token-hash verification with `POST /auth/v1/verify`. This requires a compatible test mail template. The Flutter SDK can instead run PKCE and exchange the callback code. Submit a password using `PUT /auth/v1/user` only after the configured flow establishes an authenticated recovery session. Confirm nonce or current-password requirements against the project settings. [Supabase password flow](https://supabase.com/docs/guides/auth/passwords) · [Password security](https://supabase.com/docs/guides/auth/password-security) · [PKCE](https://supabase.com/docs/guides/auth/sessions/pkce-flow)

## REST query examples

These are decoded query parameters. URL-encode the values in raw HTTP clients. A catalogue query embeds the boutique as an inner join so its approval and city filters restrict top-level product rows. [Data API](https://supabase.com/docs/guides/api) · [PostgREST operators](https://docs.postgrest.org/en/stable/references/api/tables_views.html) · [Resource embedding](https://docs.postgrest.org/en/stable/references/api/resource_embedding.html)

| Operator or parameter | Example | Meaning |
|---|---|---|
| `select` | `*,boutique!inner(id,nom,ville,statut)` | Product fields and its related boutique |
| `eq` | `actif=eq.true`, `boutique.statut=eq.approuvee`, `categorie_id=eq.3` | Exact filter, including predicates on the embedded row |
| `ilike` | `nom=ilike.%bowl%`, `boutique.ville=ilike.Fes` | Case-insensitive name substring and whole-city match |
| `and`, `gte`, `lte` | `and=(prix.gte.10,prix.lte.50)` | Inclusive price bounds |
| `gt`, `order`, `limit` | `id=gt.14&order=id.asc&limit=3` | Page of two with one lookahead row |
| Multi-column sort | `order=prix.asc,id.asc` | Price order with deterministic ID tie-breaker |
| `in` | `id=in.(14,21)` | Match specified fixture IDs |

Trim search terms and city names. Escape backslash, percent and underscore before encoding. PostgREST also allows asterisks as a wildcard alias. The app and collection reject asterisks in literal search input. Keyword search uses names. For cursor paging, retain the same search and filters on each page. If the sort changes from ID order to price order, use a cursor over both price and ID or use a separately documented offset strategy. The collection tests sorting independently from ID-cursor paging.

Example catalogue row, abbreviated to a projection

~~~json
{
  "id": 21,
  "boutique_id": 8,
  "categorie_id": 3,
  "nom": "Clay bowl",
  "prix": 19.95,
  "stock": 4,
  "image_url": null,
  "actif": true,
  "boutique": {"id": 8, "nom": "Clay studio", "ville": "Fes", "statut": "approuvee"}
}
~~~

## Error handling

| Status | What to check |
|---|---|
| `200 []` | No visible match, including rows hidden by RLS. Show an empty or unavailable state and avoid revealing whether a hidden record exists. |
| `200`, `201`, `204`, `206` | Successful reads or writes as described per endpoint. A void RPC returns no body. An exact-count page can be partial. |
| `400` | Query or validation failure. RPCs currently raise `P0001` for several business rejections. An Auth 400 can mean invalid credentials or unconfirmed email. Use the Auth code and a safe message. |
| `401` | Missing, invalid or expired authentication, or insufficient permission as an anonymous user. Refresh once using the SDK when applicable. |
| `403` | Verified caller lacks a grant or violates an enforced policy. |
| `404` | Route or RPC absent from the current API or schema cache. A hidden row is usually an empty array. |
| `409` | Constraint conflict, including duplicate review or boutique and foreign-key relationships. |
| `422`, `429` | Auth validation, account state or rate limit. Respect rate limits and avoid repeated email requests. |
| Network error or `5xx` | Offer retry for reads. After an ambiguous checkout or other write, reload server state before deciding whether to resubmit. |

Use status and documented codes for diagnostic handling. Keep raw database messages, bearer tokens and personal data out of screen messages and logs. [PostgREST errors](https://docs.postgrest.org/en/v13/references/errors.html) · [Auth errors](https://supabase.com/docs/guides/auth/debugging/error-codes)

## Postman import and execution

Use a current Postman desktop client with `pm.execution.skipRequest()`. Import **main-dor-api.postman_collection.json** and **main-dor-api.postman_environment.json** using **Import → Files**. Postman creates **Main d'Or - API Validation** as a separately named collection. Select **Main d'Or - API environment template** in the environment picker. Keep the original collection in place. [Configure a collection run](https://learning.postman.com/docs/tests-and-scripts/running-collections/intro-to-collection-runs/configure-collection-run/) · [Skip request scripting](https://learning.postman.com/docs/tests-and-scripts/write-scripts/postman-sandbox-reference/pm-execution)

1. In local environment values, set `supabase_url` and `supabase_publishable_key`. Set `run_mode=public` and leave isolation flags at their defaults. Run folder **03 - Catalogue → Public read-only tests**. Run the reviews public subgroup separately, or run the whole collection in public mode. Provide existing `product_id`, `boutique_id`, `category_id`, `keyword` and `city` to enable fixture-dependent requests. Otherwise those requests skip. Use a known matching fixture to distinguish a working filter from a valid empty result.
2. Run **catalogue-page-one** followed by **catalogue-page-two** in the same Runner session for cursor propagation. With three visible rows, page one’s raw response includes two display rows plus a lookahead. Page two returns the third using `id >` the second row’s ID. When sending requests individually, enter the second ID as local `catalogue_cursor`.
3. For authenticated reads, enter the expected account credentials privately, set `run_mode=auth` and `selected_request_id=auth-login-client` (or the equivalent artisan, admin or second client ID), and send that single request. Successful login and refresh capture tokens into local environment values and verify identity if a user ID was supplied. To persist across Runner runs, enable local variable persistence. Switch to `run_mode=read` and run the profile checks first. Then run the authenticated read subgroups for the selected role. Clear local tokens when finished. Never export a populated environment or share run results containing Auth bodies. [Postman variables](https://learning.postman.com/docs/use/send-requests/variables/variables/)
4. Use a separate disposable test project or local Supabase environment for mutations and security validation. Set `supabase_url` and `isolated_supabase_url` to that exact test origin, set `shared_supabase_url` to the shared project origin, and set `allow_isolated_operations=YES`. Set `run_mode=isolated`, enter the intended request name in `selected_request_id`, and send it individually. Each isolated mutation requires this exact request selector. For the non-mutating ownership and visibility suite, use `run_mode=security-read` with disposable fixtures. Use `verified_column_grants=YES` only after the database owner confirms the specific conditional write.
5. For a denial test, verify that its fixture is present and visible to the rightful role. Cross-user reads include positive owner controls. For checkout, inventory changes, cancellation and review eligibility, use separate known fixtures and verify before/after state in the same isolated project. See [security and coverage](security-and-coverage.md#isolated-live-acceptance).

The template starts in public mode. The collection adds no bearer header to anonymous requests and skips other run modes by default. Its local gate supplements environment discipline and does not substitute for Supabase authorization.

## Offline validation

Run the repeatable public suite from the repository root with `docs\api\run-public-api.cmd` on Windows or `node docs/api/run-public-api.cjs` with Node installed. The runner executes the public collection scripts, discovers fixtures using bounded public GETs, holds the project values in memory, and rewrites the sanitized [public API report](PUBLIC_API_TEST_REPORT.md). It rejects URL changes away from the configured Supabase origin, non-public routes and any method other than GET. For authenticated and isolated suites, use the Postman procedure above with dedicated credentials.

The [Newman runner](run-newman-public.cjs) projects the same collection into a public GET-only suite and passes its environment in memory. Use `node docs/api/run-newman-public.cjs <path-to-newman-package>` if Newman is installed outside the normal Node search path. The [Newman report](NEWMAN_PUBLIC_TEST_REPORT.md) records collection assertions. The compatible runner also counts additional fixture-presence assertions. [Newman CLI documentation](https://learning.postman.com/docs/reference/newman-cli/command-line-integration-with-newman/)

From the repository root, run `python docs/api/validate_artifacts.py` for artifact and contract consistency. With Node.js, run `node docs/api/validate-postman.cjs` to exercise the embedded scripts against synthetic responses. Both checks are offline. The Postman Runner and real authorization behavior require the separate live checks above.
