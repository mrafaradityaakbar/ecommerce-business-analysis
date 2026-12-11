-- Question: How long does delivery take and what share of orders arrives late?
-- Technique: aggregation over the shared delivered_orders view, MEDIAN, FILTER.
-- Late = delivered on a calendar day after the estimated delivery date (see sql/base_views.sql).
SELECT COUNT(*) AS delivered_orders,
       ROUND(AVG(delivery_days), 1) AS avg_delivery_days,
       ROUND(MEDIAN(delivery_days), 1) AS median_delivery_days,
       COUNT(*) FILTER (WHERE is_late) AS late_orders,
       ROUND(AVG(is_late::INT), 4) AS late_rate,
       ROUND(AVG(days_late) FILTER (WHERE is_late), 1) AS avg_days_late_when_late,
       ROUND(AVG(-days_late) FILTER (WHERE NOT is_late), 1) AS avg_days_early_when_on_time
FROM delivered_orders;
