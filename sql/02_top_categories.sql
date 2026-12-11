-- Question: Which 10 product categories bring the most revenue?
-- Technique: multi-table JOIN, LEFT JOIN to the translation table, COALESCE for missing names,
-- window function SUM() OVER () for the share of total (computed before LIMIT).
SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
       COUNT(DISTINCT oi.order_id) AS orders,
       ROUND(SUM(oi.price), 2) AS product_revenue,
       ROUND(SUM(oi.freight_value), 2) AS freight_revenue,
       ROUND(SUM(oi.price) / SUM(SUM(oi.price)) OVER (), 4) AS share_of_product_revenue
FROM order_items oi
JOIN valid_orders v USING (order_id)
JOIN products p USING (product_id)
LEFT JOIN product_category_name_translation t USING (product_category_name)
GROUP BY 1
ORDER BY product_revenue DESC
LIMIT 10;
