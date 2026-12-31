# Main d'Or hosted integration

The [OpenAPI specification](openapi.json) reflects the [deployed metadata](../database/deployed/columns.json). Use the public catalogue client for guests. Keep the signed-in client separate. Only the project cizvigmaxcycxqfdrcoi enables reviewed operations after AuthCubit has a verified matching user and known role outside password recovery. Recreate session-bound dependencies when authentication changes. Database policies still decide each operation.

## Flutter

Use the providers in app/lib/main.dart. AccountCubit handles rename and private avatar changes through AccountRepository. Use ReviewedContract for conversion, cancellation and catalogue media. Pass its address, notification and artisan adapters to the corresponding feature Cubits. Refresh profile after conversion, stock and orders after cancellation, and notifications after read updates. Keep privileged UI limited to authorized roles. The combined frontend uses its own entry point and needs the same providers when merged.

## Hosted RPCs

Send a publishable key and user bearer token. Successful void RPCs return 204. Refresh before retrying a failed or ambiguous write.

| POST path | JSON body | Effect |
|---|---|---|
| /rest/v1/rpc/devenir_artisan | {} | Converts the current eligible client. Use a disposable client only. |
| /rest/v1/rpc/modifier_mon_nom | {"p_nom":"Demo"} | Changes the caller's name. |
| /rest/v1/rpc/annuler_ma_commande | {"p_commande_id":123} | Cancels an owned pending order and restores stock once. |

Import [single-operation requests](hosted.postman_collection.json) separately. Use private local variables supabase_url, publishable_key, user_token and pending_order_id. Set allow_single_rpc in the environment to the exact RPC name only for an intended test. The guard consumes this opt-in. Keep credentials out of shared environments. The original public runner remains read-only by default.

## Images and orders

Use relative object paths. Sign product and boutique images through ImageService.public. For avatars, sign only the current user's profile.avatar_path. Never persist signed links. See x-exam-contract in OpenAPI for paths, types and limits. Upload before binding. Deactivate a product through actif instead of removing history. Never write a generated required_role. Checkout remains payment on delivery with one order per boutique. Reconcile order history before retrying checkout. Persistent idempotency is outside this release.

See [live acceptance and limitations](../database/hosted-release.md).

## Frontend handoff and remaining requirements

The separate feature/frontend snapshot at f9f1850 uses MainDorApp and its own router. Preserve that widget and navigation. Initialize Supabase once. Wrap MainDorApp with the providers from app/lib/main.dart in place of GuestMarketplaceApp. Retain the injected AuthService(client, passwordResetRedirect: ...) from main and adapt frontend calls to use AuthCubit. The frontend snapshot's zero-argument service lacks the recovery and verified-profile contract. Resolve these differences explicitly when integrating. Test guest browsing, sign-in, role changes, recovery and sign-out before shipping the combined UI.

| Requirement | Current behavior | Remaining work |
|---|---|---|
| Multiple product photos | One optional produit.image_url per product. Replacing it changes the primary image. | Agree count and ordering. Add an owned gallery relation, Storage binding policies, migration of existing paths, API models, gallery UI and authorization tests. |
| Artisan revenue | ArtisanDashboard returns order count and low stock only. | Agree date window, timezone, currency and delivery timestamp. Aggregate delivered orders only on the server, scoped to the authorized boutique. Exclude cancelled orders and test totals before showing revenue. |
| Production password recovery | SDK reset and update calls and recovery state exist. Reset requests are unavailable without SUPABASE_PASSWORD_RESET_REDIRECT. Local Mailpit testing does not establish production delivery. | Configure an approved callback in Supabase and the release build, handle platform links and route the recovery session to a new-password screen. Verify real mail delivery, expired and reused links, password update and subsequent login. Keep the action hidden until verified. |
