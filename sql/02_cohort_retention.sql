-- 02_cohort_retention.sql
-- Customer retention by first-purchase cohort.
-- month_number 0 = the month of first purchase (always 100%); month_number 3 = three months later, etc.

WITH purchases AS (
  SELECT DISTINCT
    user_id,
    DATE_TRUNC(DATE(created_at), MONTH) AS order_month
  FROM `bigquery-public-data.thelook_ecommerce.orders`
  WHERE status NOT IN ('Cancelled', 'Returned')
),

first_purchase AS (
  SELECT user_id, MIN(order_month) AS cohort_month
  FROM purchases
  GROUP BY user_id
),

activity AS (
  SELECT
    f.cohort_month,
    DATE_DIFF(p.order_month, f.cohort_month, MONTH) AS month_number,
    p.user_id
  FROM purchases AS p
  JOIN first_purchase AS f USING (user_id)
),

cohort_size AS (
  SELECT cohort_month, COUNT(*) AS customers
  FROM first_purchase
  GROUP BY cohort_month
)

SELECT
  a.cohort_month,
  s.customers AS cohort_customers,
  a.month_number,
  COUNT(DISTINCT a.user_id) AS active_customers,
  ROUND(SAFE_DIVIDE(COUNT(DISTINCT a.user_id), s.customers), 4) AS retention_rate
FROM activity AS a
JOIN cohort_size AS s USING (cohort_month)
WHERE a.month_number BETWEEN 0 AND 12
GROUP BY a.cohort_month, s.customers, a.month_number
ORDER BY a.cohort_month, a.month_number;
