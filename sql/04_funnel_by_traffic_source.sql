-- 04_funnel_by_traffic_source.sql
-- Website conversion funnel from clickstream events, split by traffic source.
-- A session counts at a stage if it contains at least one event of that type.

WITH sessions AS (
  SELECT
    session_id,
    ANY_VALUE(traffic_source) AS traffic_source,
    MAX(IF(event_type = 'product', 1, 0)) AS viewed_product,
    MAX(IF(event_type = 'cart', 1, 0)) AS added_to_cart,
    MAX(IF(event_type = 'purchase', 1, 0)) AS purchased
  FROM `bigquery-public-data.thelook_ecommerce.events`
  GROUP BY session_id
)

SELECT
  traffic_source,
  COUNT(*) AS sessions,
  SUM(viewed_product) AS product_view_sessions,
  SUM(added_to_cart) AS cart_sessions,
  SUM(purchased) AS purchase_sessions,
  ROUND(SAFE_DIVIDE(SUM(added_to_cart), SUM(viewed_product)), 4) AS view_to_cart_rate,
  ROUND(SAFE_DIVIDE(SUM(purchased), SUM(added_to_cart)), 4) AS cart_to_purchase_rate,
  ROUND(SAFE_DIVIDE(SUM(purchased), COUNT(*)), 4) AS session_conversion_rate
FROM sessions
GROUP BY traffic_source
ORDER BY sessions DESC;
