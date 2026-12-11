-- Question: Which customer states get slow or late deliveries, and do their reviews suffer?
-- Technique: GROUP BY on the shared delivered_orders view, FILTER, HAVING to drop tiny states.
SELECT customer_state,
       COUNT(*) AS delivered_orders,
       ROUND(AVG(delivery_days), 1) AS avg_delivery_days,
       ROUND(AVG(is_late::INT), 4) AS late_rate,
       ROUND(AVG(review_score), 2) AS avg_review_score
FROM delivered_orders
GROUP BY customer_state
HAVING COUNT(*) >= 100
ORDER BY late_rate DESC;
