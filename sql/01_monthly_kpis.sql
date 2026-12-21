-- 01_monthly_kpis.sql
-- Monthly management KPIs: orders, customers, net revenue, gross profit, margin,
-- average order value, return rate and month-on-month revenue growth.
-- Net revenue excludes cancelled and returned items. Gross profit = sale_price - product cost.

WITH items AS (
  SELECT
    DATE_TRUNC(DATE(oi.created_at), MONTH) AS month,
    oi.order_id,
    oi.user_id,
    oi.status,
    oi.sale_price,
    p.cost
  FROM `bigquery-public-data.thelook_ecommerce.order_items` AS oi
  JOIN `bigquery-public-data.thelook_ecommerce.products` AS p
    ON p.id = oi.product_id
  WHERE oi.status != 'Cancelled'
),

monthly AS (
  SELECT
    month,
    COUNT(DISTINCT IF(status != 'Returned', order_id, NULL)) AS orders,
    COUNT(DISTINCT IF(status != 'Returned', user_id, NULL)) AS customers,
    SUM(IF(status != 'Returned', sale_price, 0)) AS net_revenue,
    SUM(IF(status != 'Returned', sale_price - cost, 0)) AS gross_profit,
    COUNTIF(status = 'Returned') AS returned_items,
    COUNT(*) AS items_sold
  FROM items
  GROUP BY month
)

SELECT
  month,
  orders,
  customers,
  ROUND(net_revenue, 2) AS net_revenue,
  ROUND(gross_profit, 2) AS gross_profit,
  ROUND(SAFE_DIVIDE(gross_profit, net_revenue), 4) AS gross_margin,
  ROUND(SAFE_DIVIDE(net_revenue, orders), 2) AS avg_order_value,
  ROUND(SAFE_DIVIDE(returned_items, items_sold), 4) AS return_rate,
  ROUND(
    SAFE_DIVIDE(net_revenue - LAG(net_revenue) OVER (ORDER BY month),
                LAG(net_revenue) OVER (ORDER BY month)),
    4) AS revenue_mom_growth
FROM monthly
ORDER BY month;
