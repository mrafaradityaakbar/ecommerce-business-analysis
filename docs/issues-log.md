# Issues Log

Problems found while building this project, logged as they happened.

## 1. UnicodeEncodeError when printing review data

- **What happened:** The profiling script crashed with `UnicodeEncodeError: 'charmap' codec can't encode character '\U0001f51f'` while printing `order_reviews`.
- **Cause:** Review titles and messages contain emoji. The Windows console defaults to cp1252, which cannot encode them.
- **Fix:** Run scripts with `PYTHONIOENCODING=utf-8`. The data itself is fine; only console printing failed.
- **Lesson:** Free-text columns from real users carry emoji and mixed encodings. Do not assume the terminal can print everything.

## 2. Geolocation table has many points per zip prefix and points outside Brazil

- **What happened:** `geolocation` has 1,000,163 rows but only 19,015 distinct `geolocation_zip_code_prefix` values. Latitude ranges from -36.6 to 45.1 and longitude from -101.5 to 121.1, which is far outside Brazil. 42 rows fall outside Brazil's bounding box.
- **Cause:** The table stores many raw coordinate samples per 5-digit zip prefix, and some samples are bad geocodes.
- **Fix:** Planned for the distance query: drop points outside Brazil's bounding box, then average lat/lng per prefix so each prefix has exactly one row before any JOIN.
- **Lesson:** Joining on a non-unique key silently multiplies rows. Check key uniqueness before every JOIN.

## 3. Reviews and payments are not one row per order

- **What happened:** 547 orders have more than one review, 789 `review_id` values are attached to more than one order, and 2,961 orders have more than one payment row.
- **Cause:** Customers can update a review, one review can cover several orders, and one order can be paid with several methods (for example credit card plus voucher).
- **Fix:** Aggregate reviews and payments to one row per `order_id` before joining them to orders.
- **Lesson:** "One row per order" is an assumption to test, not a given.

## 4. Accidental cross join during profiling

- **What happened:** A profiling query ran for more than 2 minutes and had to be stopped.
- **Cause:** `SELECT max(...) FROM orders, order_reviews` lists two tables without a join condition, so DuckDB built every combination: about 99k x 99k = 10 billion rows.
- **Fix:** Use one scalar subquery per table: `SELECT (SELECT max(...) FROM orders), (SELECT max(...) FROM order_reviews)`.
- **Lesson:** A comma between tables is a cross join. When a simple query is slow, check the joins first.

## 5. DuckDB table macros fail when their tables do not exist yet

- **What happened:** Shared table macros (`CREATE MACRO geo_prefix() AS TABLE ...`) failed with `Catalog Error: Table with name geolocation does not exist!` when loaded before the CSV views.
- **Cause:** DuckDB 2.0 binds the table names in a table macro at creation time, not at call time.
- **Fix:** Split the file. Scalar macros (`in_period`, `haversine_km`) live in `sql/functions.sql` and load first; they need no tables. The shared tables became plain views in `sql/base_views.sql`, loaded after the CSV views.
- **Lesson:** Check when a database resolves names. It decides what can be loaded in which order, and what can be tested without data.

## 6. Same-day "repeat" orders inflate the repeat rate

- **What happened:** 867 of 2,875 customers with 2+ orders placed their second order on the same day as the first, 834 of them within one hour.
- **Cause:** Customers split one shopping session into several checkouts. Each checkout gets its own `order_id`.
- **Fix:** Count a repeat customer only when purchases fall on 2+ different calendar days (docs/decisions.md, decision 7).
- **Lesson:** A metric definition can be technically correct and still not measure the business question. "Came back" is not the same as "has two order ids".
