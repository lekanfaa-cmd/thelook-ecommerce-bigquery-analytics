-- 00_data_quality.sql
-- Data quality gate: run before any reporting.
-- Each row is one rule; failed_rows should be 0. Anything else is investigated before KPIs are published.

SELECT 'orders: missing user_id' AS check_name,
       COUNT(*) AS failed_rows
FROM `bigquery-public-data.thelook_ecommerce.orders`
WHERE user_id IS NULL

UNION ALL
SELECT 'orders: duplicate order_id',
       COUNT(*) - COUNT(DISTINCT order_id)
FROM `bigquery-public-data.thelook_ecommerce.orders`

UNION ALL
SELECT 'order_items: orphan order_id (no matching order)',
       COUNT(*)
FROM `bigquery-public-data.thelook_ecommerce.order_items` AS oi
LEFT JOIN `bigquery-public-data.thelook_ecommerce.orders` AS o
  ON o.order_id = oi.order_id
WHERE o.order_id IS NULL

UNION ALL
SELECT 'order_items: unknown product_id',
       COUNT(*)
FROM `bigquery-public-data.thelook_ecommerce.order_items` AS oi
LEFT JOIN `bigquery-public-data.thelook_ecommerce.products` AS p
  ON p.id = oi.product_id
WHERE p.id IS NULL

UNION ALL
SELECT 'order_items: sale_price <= 0',
       COUNTIF(sale_price <= 0)
FROM `bigquery-public-data.thelook_ecommerce.order_items`

UNION ALL
SELECT 'order_items: delivered before shipped',
       COUNTIF(delivered_at < shipped_at)
FROM `bigquery-public-data.thelook_ecommerce.order_items`

UNION ALL
SELECT 'products: cost above retail price',
       COUNTIF(cost > retail_price)
FROM `bigquery-public-data.thelook_ecommerce.products`

UNION ALL
SELECT 'orders: num_of_item does not match line count',
       COUNT(*)
FROM (
  SELECT o.order_id, o.num_of_item, COUNT(oi.id) AS line_count
  FROM `bigquery-public-data.thelook_ecommerce.orders` AS o
  LEFT JOIN `bigquery-public-data.thelook_ecommerce.order_items` AS oi
    ON oi.order_id = o.order_id
  GROUP BY o.order_id, o.num_of_item
) AS reconciled
WHERE num_of_item != line_count

ORDER BY check_name;
