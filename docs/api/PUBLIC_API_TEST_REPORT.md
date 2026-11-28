# Public API validation

Runtime: Node compatible Postman script runner. Public GET requests only.

Visible product sample: 3. Combined fixture: selected.

- PASS catalogue-categories (HTTP 200, 4 assertions)
- PASS catalogue-boutiques (HTTP 200, 6 assertions)
- PASS catalogue-boutique-detail (HTTP 200, 6 assertions)
- PASS catalogue-boutique-search (HTTP 200, 7 assertions)
- PASS catalogue-products (HTTP 200, 6 assertions)
- PASS catalogue-product-detail (HTTP 200, 7 assertions)
- PASS catalogue-boutique-products (HTTP 200, 6 assertions)
- PASS catalogue-product-search (HTTP 200, 7 assertions)
- PASS catalogue-category-filter (HTTP 200, 6 assertions)
- PASS catalogue-price-filter (HTTP 200, 7 assertions)
- PASS catalogue-city-filter (HTTP 200, 7 assertions)
- PASS catalogue-combined (HTTP 200, 9 assertions)
- PASS catalogue-page-one (HTTP 200, 8 assertions)
- PASS catalogue-page-two (HTTP 200, 8 assertions)
- PASS catalogue-empty (HTTP 200, 6 assertions)
- PASS reviews-list (HTTP 200, 5 assertions)

Totals: 16 passed, 0 failed, 0 skipped, 105 assertions.

The public suite checks application visibility filters. Database ownership, inactive-row RLS and mutations require isolated authenticated fixtures.
