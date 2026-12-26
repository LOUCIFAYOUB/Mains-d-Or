# Screen to backend mapping

The fetched frontend contains LoginScreen, RegisterScreen and HomeScreenPlaceholder. Other rows describe intended screens whose navigation and visual design still belong to the frontend teammate. All account-scoped Cubits receive the same AuthCubit. Use its verified profile role for role-specific destinations and keep Supabase RLS as the server boundary.

| Screen | Service and Cubit | Method and inputs | Loading, success and error | Readiness |
|---|---|---|---|---|
| LoginScreen | AuthService, shared AuthCubit | signIn(email, password) | Existing spinner while submitting. Router opens home for an authenticated session. Safe failure appears in a snackbar | Simulated and tested |
| RegisterScreen | AuthService, shared AuthCubit | signUp(name, email, password) | Existing spinner. Confirmation message keeps the form open when signup returns no session | Simulated and tested. Database assigns client. Dedicated mail workflow still requires live validation |
| HomeScreenPlaceholder | AuthService, shared AuthCubit | Read current session/profile and signOut() | Sign-out disabled while busy. Guest home can return to login | Simulated and tested. Home remains a placeholder |
| Recovery | AuthService, shared AuthCubit | requestPasswordReset(email), updatePassword(password, nonce) | Show request status. A recovery event leads to a dedicated password form. Surface typed failure | Backend ready. Production screen, allowlisted redirect and mail settings pending |
| Profile | ProfileService through AuthCubit | refreshProfile() for current user | Show loading and retry. Render role only when known | Read can be wired. Profile writes, avatar and role conversion need approved contracts |
| Catalogue and search | ProductService, BoutiqueService, CategoryService, ProductCatalogueCubit, BoutiqueCatalogueCubit | load(), setQuery(ProductQuery or keyword), loadMore(), retry() | Initial spinner, loaded rows, empty result or safe retry. Keep existing page when loading more | Public read can be wired. Generic inactive-row RLS review remains a database release gate |
| Product and boutique details | ProductService, BoutiqueService | getProductById(id), getBoutiqueById(id), getProductsForBoutique(id, afterId, pageSize) | Show loading, data or unavailable row. Retry transport failure | Public read can be wired |
| Addresses | AddressService, AddressCubit | refresh(), add(AddressInput), select(id), delete(id); gated edit(id, input) | AddressBook holds rows and selectedId. Disable writes while submitting; preserve safe errors | Own operations can be wired. Edit waits for effective column grants |
| Cart | CartService, CartCubit | refresh(), add(productId, quantity), setQuantity(productId, quantity), remove(productId) | A ready state with null data is no existing cart. Display estimated totals and stock failures. Use the shared cart for checkout | Existing-cart flow can be wired. First add requires cart initialization fix |
| Checkout | OrderService, CheckoutCubit | checkout(selectedAddressId) with the shared cart and history | Disable duplicate submits. Observe mutationCompleted. Reconcile cart and history after an ambiguous error | Existing RPC integration ready for staging. Multi-boutique and stock acceptance require isolated fixtures |
| Order history and detail | OrderService, OrderHistoryCubit, OrderDetailsCubit | refresh() at page or order scope, history(afterId), details(id) | Display saved delivery and line data. Empty page or unavailable detail is a distinct state | Own reads can be wired. Buyer cancellation awaits approved RPC |
| Artisan boutique and products | ArtisanService, ArtisanBoutiqueCubit, ArtisanProductsCubit | request(name, city, description), refresh(), add(categoryId, name, price, stock, description) scoped to own shop | Show pending status and read with retry. Gate controls while submitting | Own and approved operations can be wired. Edits, stock and availability wait for grants. Deletion undefined |
| Artisan orders and dashboard | OrderService, ArtisanService, received order Cubits, ArtisanDashboardCubit | received(boutiqueId, afterId), receivedDetails(boutiqueId, id), changeStatus(next), dashboard(boutiqueId, lowStockThreshold) | Show legal next statuses, exact count and low-stock page. Do not label bounded rows as revenue | Can wire for staging. Live ownership and transition fixtures pending. Authoritative revenue unavailable |
| Admin requests and supervision | AdminService, AdminBoutiquesCubit, admin order Cubits | pendingBoutiques(afterId), boutiqueDetails(id), approve(id), refuse(id), products(afterId), supervise(afterId) | Show pending and detail states, disable duplicate decisions, display safe authorization error | Can wire for dedicated admins in staging. Moderation and suspension have no approved surface |
| Reviews | ReviewService, ReviewCubit | list(productId, afterId), isEligible(), add(rating, comment) | Public rows, empty or error. Distinguish duplicate review and failed eligibility | Public read can be wired. Isolated write verification pending. Edit and delete lack policies |
| Notifications | NotificationService, NotificationCubit | list(unreadOnly, afterId), unreadCount(), gated markRead(id) | Show own inbox and exact unread count. Refresh after authorized update | Reads can be wired. Mark-read waits for est_lue grant |
| Image controls | MarketplaceImages contract | Existing image URLs or validate file type and size locally | Placeholder for unavailable image. Upload progress comes after Storage wiring | Display ready. Upload, replacement, deletion and additional images need approved Storage and schema |

See the [Flutter service and state reference](../api/frontend-integration.md) and [database handoff](DATABASE_HANDOFF.md).

## Guest-first screen behavior

The public home, catalogue, categories, search, filters, details, images where permitted, and public review lists pass through without auth or profile prerequisites. The home CTA may offer sign-in without requiring it.

| Intent | Guard result before login | Authorized continuation |
|---|---|---|
| Add to cart or checkout | `authenticationRequired` | Reopen the selected product/cart or checkout confirmation. Validate the current item, cart and address before the user submits |
| Address book, history, review publish | `authenticationRequired` | Verified client only. Recheck ownership and review eligibility through the backend |
| Notifications | `authenticationRequired` | Verified profile of any known role. Mark-read remains grant-gated |
| Create boutique | `authenticationRequired` | Verified artisan opens boutique creation. Client sees `conversionRequired` and conversion remains blocked |
| Admin destinations | `authenticationRequired` | Verified admin only |
| Private bucket image | No login prompt | Render a placeholder if an authorized existing URL is unavailable or expires. Guest signing remains disabled until the object mapping and policies are approved |

[Guest router contract](FRONTEND_INTEGRATION_PLAN.md#guest-first-router-contract)

## December integration contract

Keep the existing frontend theme and forms. Replace the frontend AuthBloc wiring with one app-scoped AuthCubit. Mount the public catalogue at / with createPublicCatalogueClient, provide ImageService.public(publicClient) above the router and use CatalogueImage with the product, boutiqueLogo or boutiqueImage kind. Never pass session clients to the public image cache. Relative paths are signed for five minutes and refreshed on lookup in the last 30 seconds. A load failure permits one forced refresh before fallback. Anonymous signing remains unverified.

Use MarketplaceNavigation.request and resume for protected destinations. Return to the selected screen only after server profile validation. Never replay the action. For boutiqueOnboarding, conversionRequired opens the confirmation explanation. ConversionCubit.convert requires explicit consent and defaults to contractRequired. Never assign a role from a button or RPC response. Rebuild private features after profile refresh and return to / on logout.

Keep CartCubit, client OrderHistoryCubit and CheckoutCubit together for the account lifetime. A successful empty read yields Cart.empty with null ID and timestamps. Call add normally. During uncertain checkout show order history, disable submission while needsRecovery is true and call recover() on explicit review. Both reads must succeed. Require a separate deliberate checkout tap. This in-memory lock cannot guarantee idempotency across app restarts. Reload both views when restoring an interrupted session.

Conditional edit flags stay false in production. Bind isSubmitting, failure, mutationCompleted and refreshed data separately. A committed write followed by a failed read calls for refresh only.
