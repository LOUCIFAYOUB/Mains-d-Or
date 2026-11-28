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
