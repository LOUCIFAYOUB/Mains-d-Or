# Frontend integration plan

The 28 November fetch confirmed the same frontend tip. The [isolated simulation](INTEGRATION_VALIDATION.md) applies the handoff below using the actual login, register and placeholder-home screens. The [screen mapping](SCREEN_BACKEND_MAPPING.md) distinguishes those three screens from designs still to be implemented.

The inspected frontend tip has two commits beyond the shared main baseline. The production entry initializes Supabase and delegates to a router-owned MainDorApp. The frontend branch adds go_router, equatable and get_it declarations alongside flutter_bloc. Its temporary router begins at /login and exposes /register and a placeholder home. The production theme belongs to the frontend teammate.

## Shared files to reconcile

| File | Integration action |
|---|---|
| `app/lib/main.dart` | Use the frontend entry and its router/theme for production. Keep one Supabase initialization. The backend test application imports its own auth test widget and can compile independently of this file. |
| `app/lib/data/service/auth_service.dart` | Keep the backend's injected constructor and signup fields `name`, `email` and `password`. Adapt the frontend's parameterless constructor and its `fullName` field. Remove the frontend signup role argument and buyer/artisan selector from the submitted registration flow. The database assigns `client` and the frontend reads `profile.role` after sign-in. |
| `app/pubspec.yaml` | Retain the frontend router, theme dependencies and any used DI packages. Retain one flutter_bloc constraint and the HTTP dev dependency for local HTTP tests. |
| `app/pubspec.lock` | Resolve once from the reconciled manifest and review the resulting lockfile. The tracked app lockfile matches a root ignore rule, which should be cleaned up with team agreement. |

## Session and route ownership

Use one AuthCubit as the source of session, profile and recovery state. The frontend tip's AuthBloc defines separate states and assumes a non-null user after some auth responses. Use the existing backend Cubit or adapt those frontend events and render states to it. Treat email confirmation and missing profile as explicit outcomes. Render safe typed failures where older handlers display raw exceptions. Keep the visitor catalogue route public. Protected routes can wait for role resolution and recovery routing. Supabase grants and RLS remain the access-control boundary.

The simulation replaces the frontend AuthBloc wiring directly. This requires small edits in two forms and the router, and avoids an adapter that would maintain a second session projection. The router owns post-auth navigation and the forms own feedback. Only public routes exist on the fetched frontend. Adding role-specific destinations is a separate frontend task using the verified profile role.

Create authenticated feature Cubits with the shared AuthCubit. They clear user data and discard stale reads or write completions automatically when the account changes. Dispose route-specific providers when their scope ends. Reuse the same CartCubit instance for checkout and cart screens while signed in. The shared cart instance serializes checkout against cart edits.

Wire one vertical slice at a time. Start with auth and public catalogue, then client address/cart/order reads, then approved role-specific screens. Keep conditional controls disabled until the database owner confirms the corresponding write grant. See [service signatures and examples](../api/frontend-integration.md) and [database gates](DATABASE_HANDOFF.md).

## Guest-first router contract

The earlier login-first simulation has been superseded. Set the initial route to `/`. Open the existing home design for guests and restored users. Keep catalogue reads independent of both session restoration and profile loading. Use a public read client for categories, public boutiques and products, and review lists. The public router never creates an Auth account to browse.

| Route or action | Guest behavior | Post-auth behavior |
|---|---|---|
| `/`, catalogue, search, categories, product and boutique details | Open directly | Same public read path |
| Add product, server cart, checkout, addresses, order history, review creation | Call `MarketplaceNavigation.request` for the corresponding typed destination. Open login or registration only for `authenticationRequired` | For the verified client, forward to the selected product, cart, checkout, or form. Reload current data and wait for explicit submit |
| Personal notifications | Require a real session | Allow an authenticated user with a verified profile |
| Boutique creation or artisan dashboard | Request auth, then wait for the server profile | Artisan can enter own workflows. A verified client reaches the conversion explanation with the RPC disabled pending review |
| Admin | Request auth, then wait for the server profile | Allow only a verified admin. Other roles see a denied state or return home |
| Profile editing | Request auth if guest | Remains unavailable pending database write contract |

Own one `MarketplaceNavigation` per app and close it with the router. Keep the pending action only in memory. Call `resume()` after an auth or profile state update. Interpret `null` as no transition, which includes email-confirmation or profile-loading states. Present retry or recovery for `profileUnavailable` and `recoveryRequired`. Handle `conversionRequired` as an explanatory screen until the RPC is approved. Only `allowed` maps to the requested private destination. Never execute writes inside an auth listener or GoRouter redirect. Cancel when the user backs out of authentication. Successful or rejected terminal intents are consumed, and pending actions expire after ten minutes. Account switches and logout clear pending state and private Cubits; the router explicitly returns to `/` on logout to avoid triggering a new login prompt.

Consume the pending intent from one auth-state listener and navigate to the allowed destination there. Keep repeated GoRouter redirects limited to checking access. Repeated redirect evaluations can otherwise consume an intent before navigation settles.

When using the earlier archived frontend patch, change its login-first initial location and route refresh logic in a separate reviewed integration. The simulation uses frontend base `f9f1850add95839c25353335748aba8edcdfbb5e` and backend base `f24068abb9f30df9db8901bd73d9b85ad4d8bdfd`. The actual frontend branch has login, registration and placeholder home only. Protected placeholder routes used for validation are not production screens.

## December integration contract

Keep the existing frontend theme and forms. Replace the frontend AuthBloc wiring with one app-scoped AuthCubit. Mount the public catalogue at / with createPublicCatalogueClient, provide ImageService.public(publicClient) above the router and use CatalogueImage with the product, boutiqueLogo or boutiqueImage kind. Never pass session clients to the public image cache. Relative paths are signed for five minutes and refreshed on lookup in the last 30 seconds. A load failure permits one forced refresh before fallback. Anonymous signing remains unverified.

Use MarketplaceNavigation.request and resume for protected destinations. Return to the selected screen only after server profile validation. Never replay the action. For boutiqueOnboarding, conversionRequired opens the confirmation explanation. ConversionCubit.convert requires explicit consent and defaults to contractRequired. Never assign a role from a button or RPC response. Rebuild private features after profile refresh and return to / on logout.

Keep CartCubit, client OrderHistoryCubit and CheckoutCubit together for the account lifetime. A successful empty read yields Cart.empty with null ID and timestamps. Call add normally. During uncertain checkout show order history, disable submission while needsRecovery is true and call recover() on explicit review. Both reads must succeed. Require a separate deliberate checkout tap. This in-memory lock cannot guarantee idempotency across app restarts. Reload both views when restoring an interrupted session.

Conditional edit flags stay false in production. Bind isSubmitting, failure, mutationCompleted and refreshed data separately. A committed write followed by a failed read calls for refresh only.
