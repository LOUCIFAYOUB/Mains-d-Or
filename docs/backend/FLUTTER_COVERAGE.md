# Backend line coverage

Flutter LCOV tracks executable lines in the files it instruments. The raw report is in the ignored app/coverage directory. This local report covers source execution, while API authorization and database consistency need separately provisioned integration fixtures.

- Recorded Flutter files: 33
- Total lines exercised: 1039/1425 (72.9%)
- Excluding temporary interface and entry files: 786/1006 (78.1%)

| Dart source | Hit | Recorded lines | Coverage |
|---|---:|---:|---:|
| `lib/backend_test_main.dart` | 64 | 125 | 51.2% |
| `lib/data/service/address_service.dart` | 36 | 36 | 100.0% |
| `lib/data/service/admin_service.dart` | 29 | 30 | 96.7% |
| `lib/data/service/artisan_service.dart` | 51 | 117 | 43.6% |
| `lib/data/service/auth_service.dart` | 50 | 68 | 73.5% |
| `lib/data/service/boutique_service.dart` | 16 | 17 | 94.1% |
| `lib/data/service/cart_service.dart` | 23 | 23 | 100.0% |
| `lib/data/service/catalogue_query_support.dart` | 19 | 20 | 95.0% |
| `lib/data/service/category_service.dart` | 8 | 8 | 100.0% |
| `lib/data/service/marketplace_access.dart` | 38 | 47 | 80.9% |
| `lib/data/service/notification_service.dart` | 29 | 30 | 96.7% |
| `lib/data/service/order_service.dart` | 29 | 60 | 48.3% |
| `lib/data/service/product_service.dart` | 39 | 39 | 100.0% |
| `lib/data/service/profile_service.dart` | 11 | 11 | 100.0% |
| `lib/data/service/review_service.dart` | 23 | 25 | 92.0% |
| `lib/domain/model/address.dart` | 26 | 26 | 100.0% |
| `lib/domain/model/boutique.dart` | 14 | 15 | 93.3% |
| `lib/domain/model/cart.dart` | 27 | 27 | 100.0% |
| `lib/domain/model/catalogue_query.dart` | 3 | 3 | 100.0% |
| `lib/domain/model/category.dart` | 7 | 7 | 100.0% |
| `lib/domain/model/database_values.dart` | 3 | 3 | 100.0% |
| `lib/domain/model/marketplace_images.dart` | 5 | 5 | 100.0% |
| `lib/domain/model/marketplace_notification.dart` | 9 | 9 | 100.0% |
| `lib/domain/model/marketplace_order.dart` | 29 | 34 | 85.3% |
| `lib/domain/model/product.dart` | 14 | 15 | 93.3% |
| `lib/domain/model/profile.dart` | 10 | 10 | 100.0% |
| `lib/domain/model/review.dart` | 8 | 8 | 100.0% |
| `lib/presentation/auth/auth_cubit.dart` | 82 | 94 | 87.2% |
| `lib/presentation/auth/auth_test_app.dart` | 64 | 80 | 80.0% |
| `lib/presentation/catalogue/catalogue_cubit.dart` | 40 | 43 | 93.0% |
| `lib/presentation/catalogue/catalogue_test_screen.dart` | 125 | 214 | 58.4% |
| `lib/presentation/marketplace/feature_cubits.dart` | 46 | 113 | 40.7% |
| `lib/presentation/marketplace/marketplace_cubit.dart` | 62 | 63 | 98.4% |

## Remaining coverage gaps

Priority follow-up includes artisan inventory edits after grants are verified, dashboard query edge cases, staff detail routes, live recovery, private RLS, and end-to-end checkout/stock restoration in an isolated environment. The debug screens were compiled and have focused widget tests. Some controls remain unexercised.
