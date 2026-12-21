-- 06_fulfilment_sla.sql
-- Fulfilment performance by distribution centre:
-- hours from order to shipment, hours from shipment to delivery, and share delivered within 7 days of order.

WITH shipped AS (
  SELECT
    dc.name AS distribution_center,
    TIMESTAMP_DIFF(oi.shipped_at, oi.created_at, HOUR) AS hours_to_ship,
    TIMESTAMP_DIFF(oi.delivered_at, oi.shipped_at, HOUR) AS hours_in_transit,
    TIMESTAMP_DIFF(oi.delivered_at, oi.created_at, HOUR) AS hours_to_deliver
  FROM `bigquery-public-data.thelook_ecommerce.order_items` AS oi
  JOIN `bigquery-public-data.thelook_ecommerce.products` AS p
    ON p.id = oi.product_id
  JOIN `bigquery-public-data.thelook_ecommerce.distribution_centers` AS dc
    ON dc.id = p.distribution_center_id
  WHERE oi.shipped_at IS NOT NULL
)

SELECT
  distribution_center,
  COUNT(*) AS items_shipped,
  ROUND(AVG(hours_to_ship), 1) AS avg_hours_to_ship,
  ROUND(AVG(hours_in_transit), 1) AS avg_hours_in_transit,
  COUNTIF(hours_to_deliver IS NOT NULL) AS items_delivered,
  ROUND(SAFE_DIVIDE(COUNTIF(hours_to_deliver <= 168),
                    COUNTIF(hours_to_deliver IS NOT NULL)), 4) AS delivered_within_7_days
FROM shipped
GROUP BY distribution_center
ORDER BY items_shipped DESC;
