-- Question: What share of customers buys again?
-- Technique: CTE, COUNT(DISTINCT), conditional aggregation.
-- A customer is identified by customer_unique_id. customer_id is one per order, so counting it
-- would make every customer look like a one-time buyer (shown in the last column for contrast).
-- Repeat customer = bought on 2+ different days. Several orders on the same day are usually one
-- split checkout, not a return visit (see docs/decisions.md).
WITH per_customer AS (
    SELECT customer_unique_id,
           COUNT(*) AS orders,
           COUNT(DISTINCT order_purchase_timestamp::DATE) AS purchase_days
    FROM valid_orders
    GROUP BY customer_unique_id
)
SELECT COUNT(*) AS customers,
       COUNT(*) FILTER (WHERE purchase_days >= 2) AS repeat_customers,
       ROUND(AVG((purchase_days >= 2)::INT), 4) AS repeat_rate,
       ROUND(AVG((orders >= 2)::INT), 4) AS multi_order_rate_incl_same_day,
       ROUND(AVG(orders), 3) AS avg_orders_per_customer,
       (SELECT COUNT(DISTINCT o.customer_id)
        FROM orders o JOIN valid_orders v USING (order_id)) AS customer_id_count
FROM per_customer;
