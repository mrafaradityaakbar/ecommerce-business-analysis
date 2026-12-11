-- Question: How did orders and revenue develop month by month?
-- Technique: CTE, pre-aggregating items per order before the JOIN, conditional aggregation (FILTER).
-- Revenue is split into product value (price) and freight. Canceled and unavailable orders are
-- not counted as revenue but are kept in separate "lost" columns.
WITH items AS (
    SELECT order_id,
           SUM(price) AS product_value,
           SUM(freight_value) AS freight_value
    FROM order_items
    GROUP BY order_id
),
monthly AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS month,
           o.order_status IN ('canceled', 'unavailable') AS is_lost,
           COALESCE(i.product_value, 0) AS product_value,
           COALESCE(i.freight_value, 0) AS freight_value
    FROM orders o
    LEFT JOIN items i USING (order_id)
    WHERE in_period(o.order_purchase_timestamp)
)
SELECT month,
       COUNT(*) FILTER (WHERE NOT is_lost) AS orders,
       ROUND(SUM(product_value) FILTER (WHERE NOT is_lost), 2) AS product_revenue,
       ROUND(SUM(freight_value) FILTER (WHERE NOT is_lost), 2) AS freight_revenue,
       ROUND(SUM(product_value + freight_value) FILTER (WHERE NOT is_lost), 2) AS total_revenue,
       COUNT(*) FILTER (WHERE is_lost) AS lost_orders,
       ROUND(COALESCE(SUM(product_value) FILTER (WHERE is_lost), 0), 2) AS lost_product_value,
       ROUND(COALESCE(SUM(freight_value) FILTER (WHERE is_lost), 0), 2) AS lost_freight_value
FROM monthly
GROUP BY month
ORDER BY month;
