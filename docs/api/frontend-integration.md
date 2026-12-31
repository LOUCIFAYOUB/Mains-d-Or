# Flutter API integration

**Hosted release, 31 December 2026.** Follow the [current contract and integration guide](hosted.md) for session gates, RPCs, private media and live test coverage. Older availability notes below describe earlier snapshots.

## Existing app services

Use the single injected Supabase client. Screens consume Cubits, with Supabase access inside services. The current anonymous catalogue reads require only the project publishable key. Signed-in feature requests let the Supabase SDK attach the current user’s access token. Supabase enforces ownership and roles on the server.

- Authentication and profile use [AuthService](../../app/lib/data/service/auth_service.dart), [ProfileService](../../app/lib/data/service/profile_service.dart) and [AuthCubit](../../app/lib/presentation/auth/auth_cubit.dart). Keep a restored session separate from a failed or missing profile. Wait for a known profile role before showing role-specific actions.
- Browse with [ProductService](../../app/lib/data/service/product_service.dart), [BoutiqueService](../../app/lib/data/service/boutique_service.dart) and [CategoryService](../../app/lib/data/service/category_service.dart). Use [catalogue Cubits](../../app/lib/presentation/catalogue/catalogue_cubit.dart) for search, filters, retries and paging. Reuse the same filters for the next cursor. Price sorting is documented for HTTP consumers. The current Cubits use ascending IDs.
- Catalogue products have a single optional image URL. A boutique has optional logo and image URLs. Render placeholders when URLs are absent or fail to load.

## Integration handoff

| Feature | App behavior | Backend requirement |
|---|---|---|
| Address selection | Read the current client’s addresses. For checkout, use an address ID from those rows. Display filtered-out addresses as unavailable | POST and DELETE use own-row policies. Edit stays disabled pending UPDATE grant verification |
| Cart | Present a missing cart as empty, calculate display subtotals from current prices, and show unavailable items explicitly. Keep quantities positive. Refresh after add, set or remove | Mutations call the three cart RPCs. A product price embed can be null. Use add even for Cart.empty. Never insert panier |
| Checkout | Pick an owned address and submit once. Refresh cart and orders after success or a network outcome that may have committed | Use `valider_panier`. Server determines prices, stock, order groups and delivery snapshots. Cash on delivery has no gateway call |
| Order tracking | Fetch list and lines by authorized order ID. Render the saved delivery address and saved item names/prices after checkout | Orders and lines are read through RLS. Direct status writes are outside the app contract |
| Artisan boutique and products | Create a pending boutique once, then refresh approval status. Load own products separately from the public catalogue. Enable allowed controls by returned state | Product insert requires an approved own boutique. Editing requires confirmed grants. Deletion/deactivation awaits a contract |
| Artisan/Admin order actions | Present only the transitions relevant to the current status. Submit through the status RPC and refresh both order and affected inventory views | Server still verifies the latest state and caller authorization. Terminal states are `annulee` and `livree` |
| Administration | Read pending shops and submit the chosen approve/refuse action. Scope supervision to verified read endpoints | `traiter_boutique` is admin-only and pending-only. Moderation, suspension and user management are outside the approved surface |
| Reviews | Show public reviews. Use the eligibility RPC to enable the write affordance. Handle a duplicate distinctly | RLS checks eligibility on insert. A UI check can go stale. Editing/deletion requires policy approval |
| Notifications | Query own rows, filter unread with `est_lue=eq.false`, show an empty state, and reload after marking read once enabled | Confirm the permitted column grant for writes. Notifications originate from database triggers |
| Password recovery | Keep the dedicated recovery route separate from normal authenticated destinations. Wait for the SDK recovery event, then accept the new password | Database teammate confirms Auth and mail settings. Frontend teammate owns the route and screen. Flutter backend integration calls the SDK |
| Dashboard | Use scoped exact count and low-stock reads. Use delivered-order rows as inputs for a labeled bounded subtotal only | Full-period revenue needs agreement on interval, timezone and delivered-payment convention, plus a scoped authoritative aggregate |
| Storage | Use CatalogueImage with ImageService.public for relative paths and HTTPS fallback. Introduce upload controls after the bucket contract is reviewed | Require documented bucket, ownership path, MIME/size limits and replacement sequence |

The services and Cubits below are available for the frontend teammate. Route guards help users navigate. Supabase enforces authorization. Pass the shared AuthCubit to account-scoped feature Cubits. They clear cached private data and discard late responses at account changes. Dispose them when their route scope ends. Keep server faults out of user messages and disable submission while the matching Cubit is submitting.

## Service and state reference

Each service constructor takes the initialized `SupabaseClient`. The Cubits use the existing `flutter_bloc` dependency. Screen navigation can use the frontend's `go_router` setup without adding routing to the data layer.

| Screen | Cubit and constructor | Actions and returned state |
|---|---|---|
| Authentication | `AuthCubit(AuthService(client, passwordResetRedirect: redirect))` | `signUp(name:, email:, password:)`, `signIn(email:, password:)`, `signOut()`, `refreshSession()`, `refreshProfile()`, `requestPasswordReset(email:)`, `requestPasswordReauthentication()`, `updatePassword(password:, nonce:)`. Observe user, profile, failure, loading and `requiresPasswordUpdate` |
| Catalogue | `ProductCatalogueCubit(ProductService(client))`, `BoutiqueCatalogueCubit(BoutiqueService(client))` | `load()`, `setQuery(ProductQuery(...))` or `setQuery(keyword)`, `loadMore()`, `retry()`. Consume `CatalogueState.items`, status and cursor; category and detail services return typed futures |
| Addresses | `AddressCubit(AddressService(client), auth)` | `refresh()`, `add(AddressInput)`, `select(id)`, `delete(id)`. `edit(id, AddressInput)` is gated. Data is `AddressBook` with the rows and selected ID |
| Cart | `CartCubit(CartService(client), auth)` | `refresh()`, `add(productId, quantity)`, `setQuantity(productId, quantity)`, `remove(productId)`. A ready state with null data means the cart does not exist. `Cart.estimatedTotal` is nullable and for display |
| Checkout | `CheckoutCubit(OrderService(client), auth, cartCubit, historyCubit)` | Call `checkout(addressBook.selectedId!)` after verifying the selection. Observe submission, failure and `mutationCompleted`. Inspect the refreshed cart and history if the result is ambiguous |
| Order history | `OrderHistoryCubit(orders, auth)`, `OrderHistoryCubit.received(orders, auth, boutiqueId)`, or `OrderHistoryCubit.admin(orders, auth)` | `refresh()` loads the first ID-sorted page. `OrderService.history/received/supervise` accept a descending `afterId` cursor for further pages |
| Order details | `OrderDetailsCubit(orders, auth, orderId)`, `OrderDetailsCubit.received(orders, auth, boutiqueId, orderId)`, or `OrderDetailsCubit.admin(orders, auth, orderId)` | `refresh()` returns nullable `OrderDetails` with the order and saved lines. Staff Cubits expose `changeStatus(OrderStatus)` |
| Artisan boutique | `ArtisanBoutiqueCubit(ArtisanService(client), auth)` | `refresh()`, `request(name:, city:, description:)`, gated `edit(id:, name:, city:, description:)`. Shows nullable `Boutique` with exact database status |
| Artisan products | `ArtisanProductsCubit(artisan, auth, boutiqueId)` | `refresh()`, `add(categoryId:, name:, price:, stock:, description:)`, gated `edit(id:, categoryId:, name:, price:, description:)`, `setStock(id, stock)`, and `setAvailability(id, active)` |
| Artisan dashboard | `ArtisanDashboardCubit(artisan, auth, boutiqueId, threshold: 5)` | `refresh()` returns exact order count and the first page of active low-stock products. The response has no revenue field |
| Administration | `AdminBoutiquesCubit(AdminService(client), auth)` | `refresh()`, `approve(id)`, `refuse(id)`. Use `AdminService.boutiqueDetails(id)`, `AdminService.products(afterId:)`, and the admin order Cubits for supervision |
| Reviews | `ReviewCubit(ReviewService(client), auth, productId)` | `refresh()`, `isEligible()`, and `add(rating, comment:)`. Data is a typed review list. Treat a duplicate as an existing review |
| Notifications | `NotificationCubit(NotificationService(client), auth, unreadOnly: true)` | `refresh()` yields `NotificationInbox` with a list and exact unread count. `markRead(id)` is gated |

`MarketplaceState<T>` reports `initial`, `loading`, `ready`, or `error`. Use `state.failure?.message` for safe feedback. An empty list in a ready state is a successful read. The state can keep the previous data while refreshing. Mutations set `isSubmitting`; `mutationCompleted` is separate from the read result, so a refresh failure after a successful mutation should prompt a read retry.

### Provider, builder and listener

```dart
BlocProvider(
  key: ValueKey(currentUser.id),
  create: (context) => CartCubit(CartService(client), context.read<AuthCubit>())..refresh(),
  child: BlocListener<CartCubit, MarketplaceState<Cart?>>(
    listenWhen: (previous, current) =>
        previous.mutationCompleted != current.mutationCompleted ||
        previous.failure != current.failure,
    listener: (context, state) {
      final message = state.failure?.message;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    },
    child: BlocBuilder<CartCubit, MarketplaceState<Cart?>>(
      builder: (context, state) {
        if (state.status == MarketplaceStatus.loading && state.data == null) {
          return const CircularProgressIndicator();
        }
        return Text('Items: ${state.data?.items.length ?? 0}');
      },
    ),
  ),
);
```

Use the same provider and builder pattern with each screen's data type above. For checkout, provide the existing cart and client-history Cubit instances so their visible data refreshes after submission. On recovery, observe `AuthViewState.requiresPasswordUpdate` and navigate to the allowlisted recovery route. The pinned GoTrue client uses its SDK reauthentication method; verify the route and mail behavior with the deployed Auth version before offering it in production.

### Independent backend interface

From `app/`, run `flutter run -d chrome -t lib/backend_test_main.dart`. Use the existing sign-in screen and select **Test Catalogue** to open the backend hub. **Open catalogue** launches the public catalogue; the hub offers role-scoped read checks for client, artisan and admin modules. Marketplace mutations are exercised in the mocked tests and isolated Postman suite. A temporary recovery form is shown only after a recovery event. Supply `--dart-define=SUPABASE_PASSWORD_RESET_REDIRECT=<approved URI>` when testing configured recovery.

Order transitions are `en_attente → confirmee`, `confirmee → en_preparation`, `en_preparation → expediee`, and `expediee → livree`. The first three states can move to `annulee` under the existing artisan/admin RPC. The database trigger restores stock on cancellation. Buyer cancellation awaits a separate approved policy. [Backend contract](../backend/BACKEND_CONTRACT.md)

## Guest browsing and conditional sign-in

Use `createPublicCatalogueClient(url, publishableKey)` for `CategoryService`, `BoutiqueService`, `ProductService` and public `ReviewService.list`. Keep the authenticated client for private reads and mutations. Public Postman and OpenAPI examples send the publishable key in `apikey` and no bearer header. The pinned Flutter SDK may repeat the same public key as a compatibility bearer, but this client never reads a stored user JWT. The first screen is the public marketplace. Rendering it must not wait for the profile.

`AuthViewState.phase` distinguishes restoring, guest, authenticating, profile loading, verified, failed authentication and unavailable profile. The SDK loads persisted sessions during bootstrap. Use `MarketplaceNavigation.request(destination, recordId: ...)` to ask for a typed local destination. On `authenticationRequired`, open the auth flow. A signup that requires email confirmation stays in that flow. After a verified profile, call `resume()` and re-check the current resource or role before showing the destination. Keep the confirmation and write action separate.

Protected data APIs return `MarketplaceFailure.unauthenticated` for guests. On logout, clear private state and return to the public home. Keep any CartCubit scoped to the signed-in account. Client-to-artisan conversion, profile editing and private image signing remain blocked pending verified contracts.

The reported private buckets are `images-produits` and `images-boutiques`. Render only an authorized existing HTTPS URL from the visible record and show a placeholder when missing or inaccessible. An anonymous signer would require a narrow `storage.objects` SELECT policy and a verified row-to-object mapping. Do not treat an arbitrary client-supplied object path as eligible. [Guest router contract](../backend/FRONTEND_INTEGRATION_PLAN.md#guest-first-router-contract)

## December integration contract

Keep the existing frontend theme and forms. Replace the frontend AuthBloc wiring with one app-scoped AuthCubit. Mount the public catalogue at / with createPublicCatalogueClient, provide ImageService.public(publicClient) above the router and use CatalogueImage with the product, boutiqueLogo or boutiqueImage kind. Never pass session clients to the public image cache. Relative paths are signed for five minutes and refreshed on lookup in the last 30 seconds. A load failure permits one forced refresh before fallback. Anonymous signing remains unverified.

Use MarketplaceNavigation.request and resume for protected destinations. Return to the selected screen only after server profile validation. Never replay the action. For boutiqueOnboarding, conversionRequired opens the confirmation explanation. ConversionCubit.convert requires explicit consent and defaults to contractRequired. Never assign a role from a button or RPC response. Rebuild private features after profile refresh and return to / on logout.

Keep CartCubit, client OrderHistoryCubit and CheckoutCubit together for the account lifetime. A successful empty read yields Cart.empty with null ID and timestamps. Call add normally. During uncertain checkout show order history, disable submission while needsRecovery is true and call recover() on explicit review. Both reads must succeed. Require a separate deliberate checkout tap. This in-memory lock cannot guarantee idempotency across app restarts. Reload both views when restoring an interrupted session.

Conditional edit flags stay false in production. Bind isSubmitting, failure, mutationCompleted and refreshed data separately. A committed write followed by a failed read calls for refresh only.
## Exam build · session wiring

Use one ReviewedContract per authenticated session. Default to an empty capability set. Inject AccountRepository into AccountCubit, refresh it on screen entry and recreate it on account or role changes. Call rename, replaceAvatar or clearAvatar through the Cubit. Keep signed URLs in memory only and refresh before expiry. Check mutationCompleted before retrying a failed refresh.

OrderDetailsCubit.cancelPending accepts that session's contract. Show it only to the owning buyer for a pending order. Refresh order history, product availability and notifications after success. Keep the existing staff status controls. ConversionCubit requires explicit confirmation and a profile refresh. Use the existing session-free ImageService for visitors. Never cache private avatar URLs there.

Enable edits and conversion after proving direct column grants and RPC access. Name requires 001, cancellation requires 002 and media requires 003 plus real Storage tests. Product deactivation preserves order lines. Use one primary product image until gallery semantics are approved. Dashboard order count and low-stock results do not represent delivered revenue.
