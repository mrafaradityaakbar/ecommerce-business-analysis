-- Shared views used by the numbered queries, so every query uses the same analysis period,
-- the same "late" rule and the same geo dedup. Loaded by src/db.py after the CSV views.

-- One coordinate per zip prefix: drop points outside Brazil's bounding box, then average the rest.
CREATE OR REPLACE VIEW geo_prefix AS
SELECT geolocation_zip_code_prefix AS zip_prefix,
       AVG(geolocation_lat) AS lat,
       AVG(geolocation_lng) AS lng
FROM geolocation
WHERE geolocation_lat BETWEEN -33.75 AND 5.27
  AND geolocation_lng BETWEEN -73.99 AND -34.79
GROUP BY geolocation_zip_code_prefix;

-- Orders that count as sales: in period, not canceled or unavailable, with the real customer key.
CREATE OR REPLACE VIEW valid_orders AS
SELECT o.order_id, o.order_status, o.order_purchase_timestamp,
       c.customer_unique_id, c.customer_state, c.customer_zip_code_prefix
FROM orders o
JOIN customers c USING (customer_id)
WHERE in_period(o.order_purchase_timestamp)
  AND o.order_status NOT IN ('canceled', 'unavailable');

-- Delivered orders in period with delivery time, lateness and one review score per order.
-- Late = delivered on a calendar day after the estimated delivery date.
CREATE OR REPLACE VIEW delivered_orders AS
WITH reviews AS (
    SELECT order_id, AVG(review_score) AS review_score  -- some orders have 2+ reviews
    FROM order_reviews
    GROUP BY order_id
)
SELECT o.order_id, c.customer_state,
       EPOCH(o.order_delivered_customer_date - o.order_purchase_timestamp) / 86400 AS delivery_days,
       DATE_DIFF('day', o.order_estimated_delivery_date::DATE, o.order_delivered_customer_date::DATE) AS days_late,
       o.order_delivered_customer_date::DATE > o.order_estimated_delivery_date::DATE AS is_late,
       r.review_score
FROM orders o
JOIN customers c USING (customer_id)
LEFT JOIN reviews r USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND in_period(o.order_purchase_timestamp);
