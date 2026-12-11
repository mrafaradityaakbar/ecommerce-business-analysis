-- Question: How big is each RFM segment and how much revenue does it bring?
-- Technique: same CTE chain as 07 (repeated so each file runs on its own), GROUP BY segment,
-- window functions for share of customers and share of revenue.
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
           NTILE(5) OVER (ORDER BY recency_days DESC, customer_unique_id) AS r_score,
           NTILE(5) OVER (ORDER BY monetary, customer_unique_id) AS m_score
    FROM customer
),
segmented AS (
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
)
SELECT segment,
       COUNT(*) AS customers,
       ROUND(COUNT(*) / SUM(COUNT(*)) OVER (), 4) AS share_of_customers,
       ROUND(AVG(recency_days), 0) AS avg_recency_days,
       ROUND(AVG(frequency), 2) AS avg_frequency,
       ROUND(AVG(monetary), 2) AS avg_monetary,
       ROUND(SUM(monetary), 2) AS revenue,
       ROUND(SUM(monetary) / SUM(SUM(monetary)) OVER (), 4) AS share_of_revenue
FROM segmented
GROUP BY segment
ORDER BY revenue DESC;
