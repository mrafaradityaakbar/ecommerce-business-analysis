-- Question: Does the seller-to-customer distance explain slow and late deliveries?
-- Technique: JOIN to the deduplicated geo_prefix view (one row per zip prefix), haversine distance
-- in SQL, MAX per order, CASE bucketing.
-- Distance per order = the farthest seller in the order, because delivery date and review are
-- recorded per order, not per item. Orders whose zip prefix has no coordinates go to 'unknown'.
WITH order_distance AS (
    SELECT oi.order_id,
           MAX(haversine_km(gc.lat, gc.lng, gs.lat, gs.lng)) AS distance_km
    FROM order_items oi
    JOIN orders o USING (order_id)
    JOIN customers c USING (customer_id)
    JOIN sellers s USING (seller_id)
    LEFT JOIN geo_prefix gc ON gc.zip_prefix = c.customer_zip_code_prefix
    LEFT JOIN geo_prefix gs ON gs.zip_prefix = s.seller_zip_code_prefix
    GROUP BY oi.order_id
)
SELECT CASE
           WHEN od.distance_km IS NULL THEN 'unknown'
           WHEN od.distance_km < 100 THEN '< 100 km'
           WHEN od.distance_km < 500 THEN '100-500 km'
           WHEN od.distance_km < 1000 THEN '500-1000 km'
           ELSE '> 1000 km'
       END AS distance_bucket,
       COUNT(*) AS delivered_orders,
       ROUND(COUNT(*) / SUM(COUNT(*)) OVER (), 4) AS share_of_orders,
       ROUND(AVG(od.distance_km), 0) AS avg_distance_km,
       ROUND(AVG(d.delivery_days), 1) AS avg_delivery_days,
       ROUND(AVG(d.is_late::INT), 4) AS late_rate,
       ROUND(AVG(d.review_score), 2) AS avg_review_score
FROM delivered_orders d
LEFT JOIN order_distance od USING (order_id)
GROUP BY distance_bucket
ORDER BY MIN(od.distance_km) NULLS LAST;
