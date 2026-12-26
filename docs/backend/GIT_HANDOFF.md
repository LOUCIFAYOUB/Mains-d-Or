# Git delivery handoff

## Publication review, 26 December 2026

GitHub branch tips were checked with git ls-remote. Local main and origin/main match f24068abb9f30df9db8901bd73d9b85ad4d8bdfd. The earlier delivery is published. The frontend tip remains f9f1850add95839c25353335748aba8edcdfbb5e. The delta below includes pre-existing guest-first work. Review app/lib/main.dart with the frontend owner. No staging, commit, push, merge or rebase was performed.

Exclude root platform folders, lib/, .postman/, postman/, backups, generated output, isolated harnesses, local configuration and all credentials. Review only these paths relative to main.

38 paths

```text
app/lib/data/service/cart_service.dart
app/lib/data/service/conversion_service.dart
app/lib/data/service/image_service.dart
app/lib/data/service/public_catalogue_client.dart
app/lib/domain/model/cart.dart
app/lib/domain/model/marketplace_failure.dart
app/lib/domain/model/marketplace_images.dart
app/lib/main.dart
app/lib/presentation/auth/auth_cubit.dart
app/lib/presentation/auth/auth_test_app.dart
app/lib/presentation/auth/marketplace_navigation.dart
app/lib/presentation/catalogue/catalogue_test_screen.dart
app/lib/presentation/catalogue/guest_marketplace_app.dart
app/lib/presentation/marketplace/feature_cubits.dart
app/lib/presentation/marketplace/marketplace_cubit.dart
app/test/guest_marketplace_test.dart
app/test/image_service_test.dart
app/test/marketplace_cubits_test.dart
app/test/marketplace_navigation_test.dart
app/test/marketplace_services_test.dart
docs/api/NEWMAN_PUBLIC_TEST_REPORT.md
docs/api/PUBLIC_API_TEST_REPORT.md
docs/api/database-dependencies.md
docs/api/endpoints.md
docs/api/frontend-integration.md
docs/api/main-dor-api.postman_collection.json
docs/api/openapi.json
docs/api/run-newman-public.cjs
docs/api/run-public-api.cjs
docs/api/security-and-coverage.md
docs/api/validate_artifacts.py
docs/backend/BACKEND_CONTRACT.md
docs/backend/BACKEND_DELIVERY.md
docs/backend/BACKEND_PROGRESS.md
docs/backend/DATABASE_HANDOFF.md
docs/backend/FRONTEND_INTEGRATION_PLAN.md
docs/backend/GIT_HANDOFF.md
docs/backend/SCREEN_BACKEND_MAPPING.md
```

## Historical November handoff only


## Verified baseline

After fetching origin on 28 November 2026, local main and origin/main both point to `c7d60406f8336ea08f96f34333e9055efa01c504`. The frontend branch points to `f9f1850add95839c25353335748aba8edcdfbb5e` and is two commits ahead of that baseline. Both tips match the preceding audit. The working tree contains the backend delivery and untracked local artifacts. The staging area was empty.

## Exact backend commit allowlist

This list is for review and later explicit authorization. Four paths also need coordination with the frontend teammate because both sides change them: `app/lib/main.dart`, `app/lib/data/service/auth_service.dart`, `app/pubspec.yaml` and `app/pubspec.lock`. The backend-only variants below keep the independent app and tests reproducible. The frontend integration variants are reviewed separately.

Exact path count: 85

```text
app/lib/backend_test_main.dart
app/lib/data/service/address_service.dart
app/lib/data/service/admin_service.dart
app/lib/data/service/artisan_service.dart
app/lib/data/service/auth_service.dart
app/lib/data/service/boutique_service.dart
app/lib/data/service/cart_service.dart
app/lib/data/service/catalogue_query_support.dart
app/lib/data/service/category_service.dart
app/lib/data/service/marketplace_access.dart
app/lib/data/service/notification_service.dart
app/lib/data/service/order_service.dart
app/lib/data/service/product_service.dart
app/lib/data/service/profile_service.dart
app/lib/data/service/review_service.dart
app/lib/domain/model/address.dart
app/lib/domain/model/auth_failure.dart
app/lib/domain/model/boutique.dart
app/lib/domain/model/cart.dart
app/lib/domain/model/catalogue_query.dart
app/lib/domain/model/category.dart
app/lib/domain/model/database_values.dart
app/lib/domain/model/marketplace_failure.dart
app/lib/domain/model/marketplace_images.dart
app/lib/domain/model/marketplace_notification.dart
app/lib/domain/model/marketplace_order.dart
app/lib/domain/model/product.dart
app/lib/domain/model/profile.dart
app/lib/domain/model/review.dart
app/lib/main.dart
app/lib/presentation/auth/auth_cubit.dart
app/lib/presentation/auth/auth_test_app.dart
app/lib/presentation/catalogue/catalogue_cubit.dart
app/lib/presentation/catalogue/catalogue_test_screen.dart
app/lib/presentation/marketplace/feature_cubits.dart
app/lib/presentation/marketplace/marketplace_cubit.dart
app/pubspec.lock
app/pubspec.yaml
app/test/auth_cubit_test.dart
app/test/auth_service_test.dart
app/test/backend_test_screen_test.dart
app/test/catalogue_cubit_test.dart
app/test/catalogue_models_test.dart
app/test/catalogue_screen_test.dart
app/test/catalogue_services_test.dart
app/test/marketplace_cubits_test.dart
app/test/marketplace_services_test.dart
app/test/profile_test.dart
app/test/support/catalogue_rows.dart
app/test/support/fake_auth_service.dart
app/test/widget_test.dart
docs/api/NEWMAN_PUBLIC_TEST_REPORT.md
docs/api/PUBLIC_API_TEST_REPORT.md
docs/api/README.md
docs/api/database-dependencies.md
docs/api/endpoints.md
docs/api/frontend-integration.md
docs/api/main-dor-api.postman_collection.json
docs/api/main-dor-api.postman_environment.json
docs/api/openapi.json
docs/api/run-newman-public.cjs
docs/api/run-public-api.cjs
docs/api/run-public-api.cmd
docs/api/security-and-coverage.md
docs/api/validate-postman.cjs
docs/api/validate_artifacts.py
docs/backend/BACKEND_CONTRACT.md
docs/backend/BACKEND_DELIVERY.md
docs/backend/BACKEND_PROGRESS.md
docs/backend/DATABASE_HANDOFF.md
docs/backend/FINAL_BACKEND_AUDIT.md
docs/backend/FLUTTER_COVERAGE.md
docs/backend/FRONTEND_INTEGRATION_PLAN.md
docs/backend/GIT_HANDOFF.md
docs/backend/INTEGRATION_VALIDATION.md
docs/backend/SCREEN_BACKEND_MAPPING.md
docs/backend/compare_contracts.py
docs/backend/database_columns.csv
docs/backend/database_constraints.csv
docs/backend/database_function_permissions.csv
docs/backend/database_functions.csv
docs/backend/database_permissions.csv
docs/backend/database_policies.csv
docs/backend/database_rls_status.csv
docs/backend/database_triggers.csv
```

The commit may include the eight approved metadata CSVs as inputs to the offline validators. Review the SQL metadata with the database teammate before publishing to a public audience if that audience differs from the existing team. The JSON environment template has empty credential fields. The lockfile is part of the app delivery although the inherited root ignore rule matches it.

## Exclusions

Keep .postman/, postman/, locally populated environments, keys and tokens, the existing Supabase config, all build and coverage outputs, the isolated workspace and patch, local tools, machine-specific IDE or generated settings, root android/, ios/, macos/, windows/, lib/, logs and flutter_backup.zip outside this commit. The Supabase config is already tracked at baseline and is unchanged by this delivery; the checked-in config carries a public client key. Leave excluded paths on disk.

## Publication and rollback

1. Agree on the four shared files and protect the backend-only baseline by checking the fetched main tip immediately before any approved staging.
2. With explicit approval, stage only the listed literal paths. Inspect `git diff --cached --name-status`, `git diff --cached --check` and the full staged diff. Confirm no credentials or unrelated paths have entered the index.
3. With separate approval, commit using `feat(backend): deliver marketplace integration and API contracts` and push to main after confirming a fast-forward update. Verify the published hash, then review the frontend merge using the isolated changes described in [Integration validation](INTEGRATION_VALIDATION.md). Any merge and its push require explicit approval.
4. Verify from the application directory with `flutter pub get`, `flutter analyze --no-pub`, `flutter test --no-pub`, and web builds for `lib/main.dart` and `lib/backend_test_main.dart`. From the root, run `python docs/api/validate_artifacts.py` and the offline Postman harness. The database tests remain gated to an authorized isolated instance.
5. If a published change must be undone, use an explicitly approved revert commit against the affected backend or integration commit, test that revert, and push it as a fast-forward. If the integration is still under review, leave the unmerged working copies intact. Avoid history rewriting.
