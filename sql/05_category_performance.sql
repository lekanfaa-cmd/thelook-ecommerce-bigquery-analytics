-- 05_category_performance.sql
-- Product category scorecard: revenue, profit, margin, return rate, revenue rank and top brand.

WITH lines AS (
  SELECT
    p.category,
    p.brand,
    oi.status,
    oi.sale_price,
    p.cost
  FROM `bigquery-public-data.thelook_ecommerce.order_items` AS oi
  JOIN `bigquery-public-data.thelook_ecommerce.products` AS p
    ON p.id = oi.product_id
  WHERE oi.status != 'Cancelled'
),

category_totals AS (
  SELECT
    category,
    COUNTIF(status != 'Returned') AS units_sold,
    SUM(IF(status != 'Returned', sale_price, 0)) AS net_revenue,
    SUM(IF(status != 'Returned', sale_price - cost, 0)) AS gross_profit,
    SAFE_DIVIDE(COUNTIF(status = 'Returned'), COUNT(*)) AS return_rate
  FROM lines
  GROUP BY category
),

top_brand AS (
  SELECT
    category,
    brand AS top_brand,
    SUM(sale_price) AS top_brand_revenue
  FROM lines
  WHERE status != 'Returned'
  GROUP BY category, brand
  QUALIFY ROW_NUMBER() OVER (PARTITION BY category ORDER BY SUM(sale_price) DESC, brand) = 1
)

SELECT
  RANK() OVER (ORDER BY c.net_revenue DESC) AS revenue_rank,
  c.category,
  c.units_sold,
  ROUND(c.net_revenue, 2) AS net_revenue,
  ROUND(c.gross_profit, 2) AS gross_profit,
  ROUND(SAFE_DIVIDE(c.gross_profit, c.net_revenue), 4) AS gross_margin,
  ROUND(c.return_rate, 4) AS return_rate,
  ROUND(SAFE_DIVIDE(c.net_revenue, SUM(c.net_revenue) OVER ()), 4) AS share_of_revenue,
  t.top_brand,
  ROUND(t.top_brand_revenue, 2) AS top_brand_revenue
FROM category_totals AS c
LEFT JOIN top_brand AS t USING (category)
ORDER BY revenue_rank;
