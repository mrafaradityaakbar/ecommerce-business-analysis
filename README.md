# E-commerce Business Analysis: Why Olist Customers Rarely Buy Again

[![CI](https://github.com/mrafaradityaakbar/ecommerce-business-analysis/actions/workflows/ci.yml/badge.svg)](https://github.com/mrafaradityaakbar/ecommerce-business-analysis/actions/workflows/ci.yml)
![Python](https://img.shields.io/badge/python-3.12-blue)
![DuckDB](https://img.shields.io/badge/DuckDB-2.0-FFF000)
![SQL](https://img.shields.io/badge/SQL-CTE%20%7C%20window%20functions-336791)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

A SQL-first business analysis of about 100,000 orders from Olist, a Brazilian e-commerce marketplace. It answers one question:

> **Why do Olist customers rarely buy again, and what can be done about it?**

The analysis is one story in five parts:

1. **Business overview:** order and revenue trend, top categories
2. **Delivery:** late deliveries vs review score, by customer state, and by seller-to-customer distance
3. **Retention:** what share of customers buys again, and how soon
4. **RFM segmentation:** customers grouped by recency, frequency and monetary value
5. **Recommendations:** three business actions, each backed by a number

All logic is written in SQL (JOINs, CTEs, window functions, a haversine distance in SQL) and run with DuckDB directly on the CSV files. A Jupyter notebook runs the queries, draws the charts and tells the story. The one-page summary is in [reports/insight-report.md](reports/insight-report.md).

### Scope

- Period: January 2017 to August 2018 (20 full months, see [Challenges](#challenges-during-the-project)).
- Out of scope on purpose: machine learning, a BI dashboard, a database server (DuckDB queries the CSVs in memory), and interactive maps or GIS libraries (distance is a haversine formula in SQL, regions are shown as bar charts).

## Key insights

All numbers come from the queries in `sql/`, run on the full dataset.

| Finding | Number |
| ------- | ------ |
| Customers who bought on 2+ different days | **2.17%** (2,054 of 94,707) |
| Delivered orders that arrive late | **6.8%** (avg delivery 12.5 days, median 10.2) |
| Avg review: on time vs 4-7 days late vs 8+ days late | **4.29** vs **2.11** vs about **1.7** stars |
| Late rate: seller under 100 km vs over 1,000 km away | **4.5%** vs **10.4%** |
| Late rate: Alagoas (worst state) vs São Paulo | **21.5%** vs **4.5%** |
| Correlation of late rate and avg review across states | **-0.91** |
| At Risk segment (one big purchase, gone 177+ days) | **22.7%** of customers, **41.1%** of revenue |
| Repeat customers who return within 90 days | **55%** (median 74 days) |

**Recommendations:** fix delivery on long routes and in north-eastern states first, run a win-back campaign for At Risk customers, and send a second-purchase offer within 90 days of the first order (but not to customers whose first order arrived late until that has been handled). Details in the [insight report](reports/insight-report.md).

![Review score by delay](images/04_review_by_delay.png)

![Delivery by distance](images/10_distance_buckets.png)

![RFM segments](images/08_rfm_segments.png)

More charts in [images/](images/) and in the [notebook](notebooks/analysis.ipynb).

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle: 9 CSV files covering about 100k orders from 2016 to 2018 (orders, items, payments, reviews, customers, sellers, products, category translation, geolocation).

The data is licensed **CC BY-NC-SA 4.0** by Olist, so it is not included in this repository. Download it from Kaggle and put the 9 CSV files in `data/raw/`.

## How to run

Requirements: Python 3.12. Commands are for Windows PowerShell.

```powershell
git clone https://github.com/mrafaradityaakbar/ecommerce-business-analysis.git
cd ecommerce-business-analysis
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
# put the 9 Olist CSV files in data\raw\
pytest -q                      # 15 tests, about 2 minutes with the data
jupyter notebook notebooks/analysis.ipynb
```

In the notebook, use **Kernel > Restart & Run All**. It runs every query and saves the charts to `images/`.

Without the data, `pytest` still runs the haversine test and skips the 14 data tests. That is what CI does on every push.

## SQL questions

Each file in `sql/` answers one question and starts with a comment naming the question and technique. Shared definitions live in two files loaded on every connection: `functions.sql` (analysis period, haversine distance) and `base_views.sql` (deduplicated geolocation, valid sales orders, delivered orders with lateness and review score).

| # | Question | Techniques |
| - | -------- | ---------- |
| 01 | Orders and revenue per month, product vs freight, with canceled/unavailable orders kept separate | CTE, pre-aggregation before JOIN, `FILTER` |
| 02 | Top 10 categories by product revenue | Multi-table JOIN, LEFT JOIN to translation, `COALESCE`, `SUM() OVER ()` |
| 03 | Average delivery time and share of late orders | Aggregation, `MEDIAN`, `FILTER` |
| 04 | Review score of on-time vs late orders, by days late | `CASE` buckets, window share |
| 05 | Repeat purchase rate by `customer_unique_id` | CTE, `COUNT(DISTINCT)`, conditional aggregation |
| 06 | Days between first and second purchase | `ROW_NUMBER()`, `LAG()` partitioned by customer |
| 07 | RFM score and segment per customer | Chained CTEs, `NTILE(5)`, `CASE` rules |
| 08 | Size and revenue share of each RFM segment | CTEs, `GROUP BY`, window shares |
| 09 | Orders, late rate, delivery days and review per customer state | `GROUP BY`, `HAVING` |
| 10 | Delivery and review by seller-to-customer distance bucket | Deduplicated geo JOIN, haversine in SQL, `MAX` per order, `CASE` buckets |

## Project structure

```
sql/                    functions.sql, base_views.sql and the 10 numbered queries
src/db.py               DuckDB connection: CSVs as views, shared SQL loaded, run_sql()
notebooks/analysis.ipynb  The analysis story: queries, tables, charts, interpretation
images/                 Charts saved by the notebook
reports/insight-report.md  One-page summary for a business reader
docs/issues-log.md      Problems met while building, with cause and fix
docs/decisions.md       Design and metric decisions with alternatives
tests/                  pytest: SQL runs, metric sanity checks, haversine
.github/workflows/ci.yml  Tests on every push
```

## Challenges during the project

Problems met while building, with cause and fix. Full log in [docs/issues-log.md](docs/issues-log.md), design choices in [docs/decisions.md](docs/decisions.md).

| Challenge | Cause | How it was handled |
| --------- | ----- | ------------------ |
| `customer_id` makes everyone a one-time buyer | It is created per order: 99,441 ids for 99,441 orders, but only 96,096 real customers | All customer metrics use `customer_unique_id` |
| Same-day "repeat" orders | 867 of 2,875 multi-order customers placed the second order the same day, 834 within an hour: split checkouts | Repeat = purchases on 2+ different days (2.17% instead of 3.04%) |
| Geolocation multiplies rows | 1,000,163 rows for 19,015 zip prefixes, and 42 points outside Brazil | Drop points outside Brazil's bounding box, average lat/lng per prefix, test that each prefix has one row |
| Reviews and payments are not one per order | 547 orders have 2+ reviews, 2,961 have 2+ payment rows | Aggregate per order before every JOIN |
| Truncated months at both ends | 2016 has 329 orders; Sep to Oct 2018 has 20, 19 of them canceled. Whole orders are missing, so nothing can be filled in | Analysis period Jan 2017 to Aug 2018 |
| "Late" depended on the time of day | The estimated date has no time, so a parcel arriving at 14:00 on the promised day counted as late | Compare calendar dates: 6.8% late instead of 8.1% |
| DuckDB table macros failed to load | DuckDB 2.0 binds tables when a macro is created, before the CSV views exist | Scalar macros in `functions.sql` (testable without data), shared tables as views in `base_views.sql` |
| Emoji crashed console output | Review text contains emoji, the Windows console uses cp1252 | Print with `PYTHONIOENCODING=utf-8` |

## Limitations

- **One marketplace, one country, 2017 to 2018.** Patterns may not hold for other markets or for Olist today.
- **Correlation, not causation.** Late orders get worse reviews and the effect grows with delay, but this data cannot prove that lateness causes customers not to return. This analysis does not test whether a late first order lowers the chance of a second one.
- **Analysis period is a choice.** 2016 and Sep to Oct 2018 are excluded because they are incomplete.
- **Repeat rate is slightly understated.** Customers who first bought in mid-2018 had only weeks to come back before the data ends.
- **Distance is a straight line**, not the road route, and is measured between the average coordinates of zip prefixes, not exact addresses.
- **Some locations are unknown.** 0.28% of customers and 0.23% of sellers have a zip prefix with no coordinates; 0.5% of delivered orders fall in the `unknown` distance bucket.
- **RFM thresholds are relative.** `NTILE(5)` splits customers into equal groups, so "high spend" means top 40% in this data, not a fixed amount. Frequency is used as 1 vs 2+ because almost everyone bought once.
- **Revenue is item price plus freight**, not `payment_value`. The two totals differ by 2,870 BRL (0.02%).

## License

Code: MIT, see [LICENSE](LICENSE). Data: CC BY-NC-SA 4.0 by Olist, not included.

## Author

Muhammad Rafa Raditya Akbar, Computer Science (Database Technology), BINUS University. GitHub: [mrafaradityaakbar](https://github.com/mrafaradityaakbar)
