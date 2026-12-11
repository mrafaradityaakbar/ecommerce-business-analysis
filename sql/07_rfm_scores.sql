-- Question: How recent, frequent and valuable is each customer (RFM), and which segment are they in?
-- Technique: chained CTEs, NTILE(5) window function, CASE rules for segments.
-- Recency = days from the customer's last purchase to the last purchase in the data.
-- Frequency = distinct purchase days. NTILE on frequency is meaningless here because almost
-- everyone bought once, so frequency is used as a raw count (1 vs 2+).
-- Monetary = item price + freight paid by the customer. Segment rules: docs/decisions.md.
WITH order_value AS (
    SELECT order_id, SUM(price + freight_value) AS order_value
    FROM order_items
    GROUP BY order_id
),
customer AS (
    SELECT v.customer_unique_id,
           DATE_DIFF('day', MAX(v.order_purchase_timestamp)::DATE,
                     (SELECT MAX(order_purchase_timestamp)::DATE FROM valid_orders)) AS recency_days,
           COUNT(DISTINCT v.order_purchase_timestamp::DATE) AS frequency,
           ROUND(COALESCE(SUM(ov.order_value), 0), 2) AS monetary
    FROM valid_orders v
    LEFT JOIN order_value ov USING (order_id)
    GROUP BY v.customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC, customer_unique_id) AS r_score,  -- 5 = most recent
           NTILE(5) OVER (ORDER BY monetary, customer_unique_id) AS m_score            -- 5 = highest spend
    FROM customer
)
SELECT *,
       CASE
           WHEN frequency >= 2 AND r_score >= 4 THEN 'Champions'
           WHEN frequency >= 2 THEN 'Loyal'
           WHEN r_score >= 4 THEN 'New'
           WHEN m_score >= 4 THEN 'At Risk'
           WHEN r_score = 3 THEN 'Hibernating'
           ELSE 'Lost'
       END AS segment
FROM scored
ORDER BY customer_unique_id;
