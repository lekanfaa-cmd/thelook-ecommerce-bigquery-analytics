-- 03_rfm_segmentation.sql
-- RFM (Recency, Frequency, Monetary) customer segmentation.
-- Each customer is scored 1-5 on each dimension with NTILE, then mapped to an action-oriented segment.
-- Recency is measured from the day after the latest order in the data, so results are reproducible.

WITH customer_orders AS (
  SELECT
    o.user_id,
    MAX(DATE(o.created_at)) AS last_order_date,
    COUNT(DISTINCT o.order_id) AS frequency,
    SUM(oi.sale_price) AS monetary
  FROM `bigquery-public-data.thelook_ecommerce.orders` AS o
  JOIN `bigquery-public-data.thelook_ecommerce.order_items` AS oi
    ON oi.order_id = o.order_id
  WHERE o.status NOT IN ('Cancelled', 'Returned')
    AND oi.status NOT IN ('Cancelled', 'Returned')
  GROUP BY o.user_id
),

reference AS (
  SELECT DATE_ADD(MAX(last_order_date), INTERVAL 1 DAY) AS as_of_date
  FROM customer_orders
),

scored AS (
  SELECT
    c.user_id,
    DATE_DIFF(r.as_of_date, c.last_order_date, DAY) AS recency_days,
    c.frequency,
    c.monetary,
    NTILE(5) OVER (ORDER BY DATE_DIFF(r.as_of_date, c.last_order_date, DAY) DESC) AS r_score,
    NTILE(5) OVER (ORDER BY c.frequency, c.monetary) AS f_score,
    NTILE(5) OVER (ORDER BY c.monetary) AS m_score
  FROM customer_orders AS c
  CROSS JOIN reference AS r
),

segmented AS (
  SELECT
    *,
    CASE
      WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
      WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal'
      WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'
      WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
      WHEN r_score <= 2 AND f_score <= 2 AND m_score >= 4 THEN 'Cannot Lose'
      WHEN r_score <= 2 THEN 'Hibernating'
      ELSE 'Needs Attention'
    END AS segment
  FROM scored
)

SELECT
  segment,
  COUNT(*) AS customers,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()), 4) AS share_of_customers,
  ROUND(AVG(recency_days), 1) AS avg_recency_days,
  ROUND(AVG(frequency), 2) AS avg_orders,
  ROUND(AVG(monetary), 2) AS avg_spend,
  ROUND(SUM(monetary), 2) AS total_spend,
  ROUND(SAFE_DIVIDE(SUM(monetary), SUM(SUM(monetary)) OVER ()), 4) AS share_of_revenue
FROM segmented
GROUP BY segment
ORDER BY total_spend DESC;
