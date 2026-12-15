-- 3.5 Uji kualitas silver.orders (sebelum MERGE)
SELECT
  COUNT(*) AS silver_rows,
  COUNT(DISTINCT order_id) AS distinct_orders,
  COUNTIF(customer_state IS NULL) AS tanpa_state,
  MIN(purchase_yyyymm) AS bulan_awal,
  MAX(purchase_yyyymm) AS bulan_akhir
FROM `uas-dwh-olist-516715.silver.orders`;

-- Hasil: silver_rows = 88605, distinct_orders = 88605 (0 duplikat),
-- tanpa_state = 0, bulan_awal = 201609, bulan_akhir = 201810.
-- 88605 = 99441 (bronze.orders) - 10836 (order staging yang identik dengan bronze).