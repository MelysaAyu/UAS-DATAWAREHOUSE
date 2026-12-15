CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.orders`
PARTITION BY RANGE_BUCKET(purchase_yyyymm, GENERATE_ARRAY(201601, 201901, 1))
CLUSTER BY customer_state, order_status
AS
SELECT
  o.order_id,
  o.customer_id,
  c.state AS customer_state,
  LOWER(TRIM(o.order_status)) AS order_status,
  o.order_purchase_timestamp,
  EXTRACT(YEAR FROM o.order_purchase_timestamp) * 100
    + EXTRACT(MONTH FROM o.order_purchase_timestamp) AS purchase_yyyymm,
  o.order_approved_at AS approved_at,
  o.order_delivered_carrier_date AS delivered_carrier_at,
  o.order_delivered_customer_date AS delivered_customer_at,
  o.order_estimated_delivery_date AS estimated_delivery_at,
  TIMESTAMP_DIFF(o.order_delivered_customer_date, o.order_purchase_timestamp, DAY) AS delivery_days,
  CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
       WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1
       ELSE 0 END AS is_late
FROM `uas-dwh-olist-516715.bronze.orders` o
LEFT JOIN `uas-dwh-olist-516715.silver.customers` c
  ON o.customer_id = c.customer_id
WHERE o.order_id IS NOT NULL
  AND o.order_purchase_timestamp IS NOT NULL
  AND NOT EXISTS (
    SELECT 1
    FROM `uas-dwh-olist-516715.bronze.orders_staging` s
    WHERE s.order_id = o.order_id
      AND s.order_status IS NOT DISTINCT FROM o.order_status
      AND s.order_delivered_customer_date IS NOT DISTINCT FROM o.order_delivered_customer_date
      AND s.order_delivered_carrier_date  IS NOT DISTINCT FROM o.order_delivered_carrier_date
  )
QUALIFY ROW_NUMBER() OVER (PARTITION BY o.order_id ORDER BY o.order_purchase_timestamp DESC) = 1;