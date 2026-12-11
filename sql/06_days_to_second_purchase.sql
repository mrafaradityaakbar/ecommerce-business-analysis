-- Question: For customers who come back, how many days pass between the first and second purchase?
-- Technique: CTE, window functions ROW_NUMBER() and LAG() partitioned by customer.
-- Works on distinct purchase days, so a same-day split checkout is not counted as a return.
-- Returns one row per repeat customer; the notebook plots the distribution.
WITH purchase_days AS (
    SELECT DISTINCT customer_unique_id, order_purchase_timestamp::DATE AS purchase_day
    FROM valid_orders
),
ranked AS (
    SELECT customer_unique_id,
           purchase_day,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchase_day) AS nth_purchase,
           LAG(purchase_day) OVER (PARTITION BY customer_unique_id ORDER BY purchase_day) AS previous_day
    FROM purchase_days
)
SELECT customer_unique_id,
       previous_day AS first_purchase_day,
       purchase_day AS second_purchase_day,
       DATE_DIFF('day', previous_day, purchase_day) AS days_to_second_purchase
FROM ranked
WHERE nth_purchase = 2
ORDER BY days_to_second_purchase;
