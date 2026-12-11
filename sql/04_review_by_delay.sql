-- Question: Do late orders get worse reviews, and does it get worse the later they are?
-- Technique: CASE bucketing, aggregation per bucket, window function for each bucket's share.
-- Reviews are averaged per order first (inside delivered_orders) so orders with 2 reviews count once.
SELECT CASE
           WHEN days_late <= 0 THEN 'on time'
           WHEN days_late <= 3 THEN 'late 1-3 days'
           WHEN days_late <= 7 THEN 'late 4-7 days'
           WHEN days_late <= 14 THEN 'late 8-14 days'
           ELSE 'late 15+ days'
       END AS delay_bucket,
       COUNT(*) AS orders,
       ROUND(COUNT(*) / SUM(COUNT(*)) OVER (), 4) AS share_of_orders,
       ROUND(AVG(review_score), 2) AS avg_review_score,
       ROUND(AVG((review_score <= 2)::INT), 4) AS low_score_rate
FROM delivered_orders
WHERE review_score IS NOT NULL
GROUP BY delay_bucket
ORDER BY MIN(days_late);
