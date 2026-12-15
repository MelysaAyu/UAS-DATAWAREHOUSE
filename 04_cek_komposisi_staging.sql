SELECT
  COUNT(*) AS total_staging,
  COUNTIF(MOD(ABS(FARM_FINGERPRINT(order_id)), 10) = 0) AS baris_baru,
  COUNTIF(MOD(ABS(FARM_FINGERPRINT(order_id)), 100) = 1) AS baris_update
FROM `uas-dwh-olist-516715.bronze.orders_staging`;