CREATE OR REPLACE TABLE `uas-dwh-olist-516715.bronze.orders_staging` AS
SELECT *, CURRENT_TIMESTAMP() AS ingested_at
FROM `uas-dwh-olist-516715.bronze.orders`
WHERE MOD(ABS(FARM_FINGERPRINT(order_id)), 10) = 0

UNION ALL

SELECT * REPLACE (
  'delivered' AS order_status,
  COALESCE(order_delivered_customer_date, order_estimated_delivery_date) AS order_delivered_customer_date
), CURRENT_TIMESTAMP() AS ingested_at
FROM `uas-dwh-olist-516715.bronze.orders`
WHERE MOD(ABS(FARM_FINGERPRINT(order_id)), 100) = 1;