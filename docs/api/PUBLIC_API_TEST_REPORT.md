# Public API validation

Runtime: Node compatible Postman script runner. Public GET requests only.

Visible product sample: 0. Combined fixture: unavailable.

- PASS catalogue-categories (HTTP 200, 4 assertions)
- PASS catalogue-boutiques (HTTP 200, 6 assertions)
- PASS catalogue-boutique-detail (HTTP 200, 6 assertions)
- PASS catalogue-boutique-search (HTTP 200, 7 assertions)
- PASS catalogue-products (HTTP 200, 6 assertions)
- SKIP catalogue-product-detail (fixture or cursor unavailable)
- PASS catalogue-boutique-products (HTTP 200, 5 assertions)
- SKIP catalogue-product-search (fixture or cursor unavailable)
- SKIP catalogue-category-filter (fixture or cursor unavailable)
- PASS catalogue-price-filter (HTTP 200, 7 assertions)
- SKIP catalogue-city-filter (fixture or cursor unavailable)
- SKIP catalogue-combined (fixture or cursor unavailable)
- PASS catalogue-page-one (HTTP 200, 8 assertions)
- SKIP catalogue-page-two (fixture or cursor unavailable)
- PASS catalogue-empty (HTTP 200, 6 assertions)
- SKIP reviews-list (fixture or cursor unavailable)

Totals: 9 passed, 0 failed, 7 skipped, 55 assertions.

The public suite checks application visibility filters. Database ownership, inactive-row RLS and mutations require isolated authenticated fixtures.
