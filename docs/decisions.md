# Decisions

## 1. DuckDB querying the CSVs directly

- **Chosen:** DuckDB in-memory, with one view per CSV (`src/db.py`). View names drop the `olist_` prefix and `_dataset` suffix, so `olist_orders_dataset.csv` becomes `orders`.
- **Alternatives:** PostgreSQL or SQLite with a load step.
- **Why:** No server to install, full SQL (CTEs, window functions), and it reads 1M-row CSVs in seconds. Views mean no copy of the data on disk.

## 2. Count customers with `customer_unique_id`, not `customer_id`

- **Chosen:** All customer-level metrics (repeat rate, RFM) group by `customer_unique_id`.
- **Alternatives:** `customer_id`.
- **Why:** Profiling shows 99,441 `customer_id` values for 99,441 orders, so `customer_id` is one per order. There are only 96,096 `customer_unique_id` values. Using `customer_id` would make every customer look like a one-time buyer and the repeat rate would be 0%.

## 3. Zip prefixes stay as text

- **Chosen:** Keep `customer_zip_code_prefix`, `seller_zip_code_prefix` and `geolocation_zip_code_prefix` as VARCHAR.
- **Alternatives:** Cast to integer.
- **Why:** DuckDB already reads them as VARCHAR, which keeps leading zeros (for example `01003`). All three columns have the same type, so they join directly.

## 4. Analysis period: January 2017 to August 2018

- **Chosen:** Only orders purchased from 2017-01-01 up to 2018-08-31 (macro `in_period` in `sql/functions.sql`).
- **Alternatives:** Use all data (Sep 2016 to Oct 2018), or impute the missing months.
- **Why:** The edges are missing whole orders, not single columns, so there is nothing to fill in. 2016 has only 329 orders (Sep 4, Oct 324, Nov 0, Dec 1), while 2017 months have 800 to 7,500. After 2018-08-29 there are only 1 to 4 orders per day, and Sep to Oct 2018 has 20 orders, of which 19 are canceled. The last review in the data is dated 2018-08-31, so the dataset snapshot ends there. Keeping these months would show fake drops in the monthly trend. The 20-month window keeps every full month.

## 5. Revenue split into product value and freight; lost orders kept separately

- **Chosen:** Revenue comes from `order_items`: `price` is product revenue, `freight_value` is freight revenue, and their sum is total revenue. Orders with status `canceled` or `unavailable` are excluded from revenue but reported in separate `lost_*` columns in query 01.
- **Alternatives:** `payment_value` from `order_payments`, or counting all statuses as revenue.
- **Why:** `payment_value` mixes product and freight in one number; summed over all orders it differs from the item total by 2,870 BRL. One delivered order has no payment row at all. Items give a clean split per product, which category analysis needs. Lost orders are not sales, but hiding them would hide a cost, so they stay visible.

## 6. "Late" compares calendar dates, not timestamps

- **Chosen:** An order is late when `order_delivered_customer_date::DATE > order_estimated_delivery_date::DATE`. Only `delivered` orders with a delivery date are used.
- **Alternatives:** Compare the full timestamps.
- **Why:** The estimated date has no time (always 00:00). With a timestamp comparison, a parcel that arrives at 14:00 on the promised day counts as late. The date rule gives a late rate of 6.79%; the timestamp rule would give 8.13%.

## 7. Repeat customer = purchases on 2+ different days

- **Chosen:** A customer (by `customer_unique_id`) is a repeat customer when they bought on at least two distinct calendar days.
- **Alternatives:** Any customer with 2+ orders.
- **Why:** Of 2,875 customers with 2+ orders, 867 placed the second order on the same day as the first, and 834 within one hour. That is a split checkout, not a return visit. Counting it would raise the repeat rate from 2.17% to 3.04% without anyone actually coming back. Query 05 shows both numbers.

## 8. Shared definitions live in `sql/functions.sql` and `sql/base_views.sql`

- **Chosen:** The period filter and haversine formula are DuckDB macros; the geo dedup (`geo_prefix`), sales orders (`valid_orders`) and delivered orders with lateness and review (`delivered_orders`) are views. `src/db.py` loads them on every connection.
- **Alternatives:** Repeat the same CTEs in every numbered query.
- **Why:** Late rate, period and review score are used by 4 queries. One definition means the numbers in different sections always agree. `functions.sql` needs no data, so the haversine test also runs in CI where the CSVs are not available.

## 9. One review score per order (average)

- **Chosen:** When an order has more than one review, its review score is the average of them.
- **Alternatives:** Keep only the latest review, or join reviews directly.
- **Why:** Joining directly would count 547 orders twice. In 345 of those 547 orders all reviews have the same score; across all 547 the average differs from the latest review by 0.38 points on average. These orders are 0.6% of all orders, so the choice barely moves any result, and the average uses all the feedback the customer gave.

## 10. RFM scoring and segment rules

- **Chosen:** Recency = days from the customer's last purchase to the last purchase in the data. Frequency = distinct purchase days. Monetary = item price + freight. Recency and monetary are scored 1 to 5 with `NTILE(5)` (customer id as tie-breaker so results are reproducible). Frequency stays a raw count. Segments, checked top to bottom:

  | Segment | Rule |
  |---|---|
  | Champions | frequency >= 2 and R >= 4 |
  | Loyal | frequency >= 2 (and R <= 3) |
  | New | frequency = 1 and R >= 4 |
  | At Risk | frequency = 1, R <= 3 and M >= 4 |
  | Hibernating | frequency = 1, R = 3 and M <= 3 |
  | Lost | everyone else (frequency = 1, R <= 2, M <= 3) |

- **Alternatives:** `NTILE(5)` on frequency too, giving a classic 125-cell RFM grid.
- **Why:** 97.8% of customers bought on one day only, so `NTILE` on frequency would put identical customers into different scores at random. Using frequency as 1 vs 2+ keeps the split honest. Query 08 repeats the CTE chain of query 07 so each file runs on its own.

## 11. Seller-to-customer distance = farthest seller per order

- **Chosen:** For each order, take the maximum haversine distance across its sellers.
- **Alternatives:** Distance per order item.
- **Why:** Delivery date, lateness and review are recorded per order. Per-item distance would count multi-item orders several times against one delivery outcome. Only 1,278 orders have more than one seller, and the farthest seller is the one that decides when the order is complete. Orders with no coordinates for the customer or every seller go to an `unknown` bucket (477 delivered orders, 0.50%).

## 12. Notebook is saved with its outputs; charts avoid dual axes

- **Chosen:** `notebooks/analysis.ipynb` is committed after a full run, with tables and charts visible. Charts are saved to `images/` as PNG. Two measures with different scales (orders and revenue, late rate and delivery days) go into separate panels instead of one chart with two y-axes.
- **Alternatives:** Strip outputs before committing; dual-axis charts.
- **Why:** The data is not in the repo, so a reviewer on GitHub can only see results if the outputs are saved. Dual axes let the chart author pick scales that suggest a relationship that is not there; separate panels are read correctly.

## 13. Data tests skip when the CSVs are missing

- **Chosen:** Tests that need the Olist data are marked `skipif` when `data/raw` has no CSVs. The haversine test needs no data and always runs.
- **Alternatives:** Commit a small sample of the data as a test fixture.
- **Why:** The CC BY-NC-SA licence and the repo rule keep the data off GitHub, so CI has no CSVs. A hand-made sample would test the SQL against data shaped by the person who wrote the SQL, which proves little. Locally, with the real data, all 15 tests run, including a check that query 08 and query 07 put every customer in the same segment.
