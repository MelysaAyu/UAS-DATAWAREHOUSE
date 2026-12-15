-- 3.1a Diagnosis staging
SELECT
  COUNT(*) AS staging_rows,
  COUNT(DISTINCT order_id) AS staging_distinct,
  COUNTIF(order_id IN (SELECT order_id FROM `uas-dwh-olist-516715.bronze.orders`)) AS sudah_ada,
  COUNTIF(order_id NOT IN (SELECT order_id FROM `uas-dwh-olist-516715.bronze.orders`)) AS order_baru,
  MIN(ingested_at) AS min_ingest,
  MAX(ingested_at) AS max_ingest
FROM `uas-dwh-olist-516715.bronze.orders_staging`;

-- 3.1b Perbandingan staging vs orders
SELECT
  COUNT(*) AS total,
  COUNTIF(s.order_status IS DISTINCT FROM o.order_status) AS beda_status,
  COUNTIF(s.order_delivered_customer_date IS DISTINCT FROM o.order_delivered_customer_date) AS beda_tgl_terima,
  COUNTIF(s.order_delivered_carrier_date IS DISTINCT FROM o.order_delivered_carrier_date) AS beda_tgl_kirim
FROM `uas-dwh-olist-516715.bronze.orders_staging` s
JOIN `uas-dwh-olist-516715.bronze.orders` o USING (order_id);

-- Catatan hasil: staging 10.861 baris, semua order sudah ada di bronze.orders;
-- 25 order berbeda status/tanggal terima, 10.836 identik.