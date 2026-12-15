-- =====================================================================
-- 07_merge.sql
-- Langkah 3.7: Incremental load (CDC) bronze.orders_staging -> silver.orders
-- Prasyarat: silver.orders berisi 88.605 baris (sebelum load inkremental)
--
-- CATATAN BATASAN PLATFORM
-- BigQuery Sandbox (tanpa billing) memblokir pernyataan DML (MERGE, UPDATE,
-- INSERT, DELETE). Menjalankan Opsi A menghasilkan error:
--   "Billing has not been enabled for this project. DML queries are not
--    allowed in the free tier."
-- (bukti: screenshot 07_error_billing_merge.png)
-- Karena itu proyek ini menjalankan Opsi B, yaitu upsert yang setara dan
-- hanya memakai DDL (CREATE OR REPLACE TABLE), yang diizinkan di Sandbox.
-- Opsi A tetap dilampirkan sebagai skrip produksi bila billing diaktifkan.
-- =====================================================================


-- ---------------------------------------------------------------------
-- OPSI A: MERGE (skrip produksi; memerlukan billing aktif)
-- Tidak dijalankan di Sandbox.
-- ---------------------------------------------------------------------
/*
MERGE `uas-dwh-olist-516715.silver.orders` T
USING (
  SELECT
    s.order_id,
    s.customer_id,
    c.state AS customer_state,
    LOWER(TRIM(s.order_status)) AS order_status,
    s.order_purchase_timestamp,
    EXTRACT(YEAR FROM s.order_purchase_timestamp) * 100
      + EXTRACT(MONTH FROM s.order_purchase_timestamp) AS purchase_yyyymm,
    s.order_approved_at AS approved_at,
    s.order_delivered_carrier_date AS delivered_carrier_at,
    s.order_delivered_customer_date AS delivered_customer_at,
    s.order_estimated_delivery_date AS estimated_delivery_at,
    TIMESTAMP_DIFF(s.order_delivered_customer_date, s.order_purchase_timestamp, DAY) AS delivery_days,
    CASE WHEN s.order_delivered_customer_date IS NULL THEN NULL
         WHEN s.order_delivered_customer_date > s.order_estimated_delivery_date THEN 1
         ELSE 0 END AS is_late
  FROM `uas-dwh-olist-516715.bronze.orders_staging` s
  LEFT JOIN `uas-dwh-olist-516715.silver.customers` c
    ON s.customer_id = c.customer_id
  WHERE s.order_id IS NOT NULL
    AND s.order_purchase_timestamp IS NOT NULL
  QUALIFY ROW_NUMBER() OVER (PARTITION BY s.order_id ORDER BY s.ingested_at DESC) = 1
) S
ON T.order_id = S.order_id
WHEN MATCHED AND (
     T.order_status          IS DISTINCT FROM S.order_status
  OR T.delivered_customer_at IS DISTINCT FROM S.delivered_customer_at
  OR T.delivered_carrier_at  IS DISTINCT FROM S.delivered_carrier_at
) THEN UPDATE SET
  order_status          = S.order_status,
  approved_at           = S.approved_at,
  delivered_carrier_at  = S.delivered_carrier_at,
  delivered_customer_at = S.delivered_customer_at,
  estimated_delivery_at = S.estimated_delivery_at,
  delivery_days         = S.delivery_days,
  is_late               = S.is_late
WHEN NOT MATCHED THEN INSERT
  (order_id, customer_id, customer_state, order_status, order_purchase_timestamp,
   purchase_yyyymm, approved_at, delivered_carrier_at, delivered_customer_at,
   estimated_delivery_at, delivery_days, is_late)
VALUES
  (S.order_id, S.customer_id, S.customer_state, S.order_status, S.order_purchase_timestamp,
   S.purchase_yyyymm, S.approved_at, S.delivered_carrier_at, S.delivered_customer_at,
   S.estimated_delivery_at, S.delivery_days, S.is_late);
*/


-- ---------------------------------------------------------------------
-- OPSI B: Upsert setara MERGE memakai DDL (DIJALANKAN di Sandbox)
-- Logika: ambil semua baris staging (baru + berubah) lalu gabungkan dengan
-- baris silver lama yang order_id-nya TIDAK ada di staging. Kedua bagian
-- tidak saling tumpang tindih, sehingga tidak ada duplikat.
-- ---------------------------------------------------------------------

-- Sebelum: diharapkan 88605 baris
SELECT COUNT(*) AS baris_sebelum, COUNT(DISTINCT order_id) AS order_unik
FROM `uas-dwh-olist-516715.silver.orders`;

CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.orders`
PARTITION BY RANGE_BUCKET(purchase_yyyymm, GENERATE_ARRAY(201601, 201901, 1))
CLUSTER BY customer_state, order_status
AS
WITH stg AS (
  SELECT
    s.order_id,
    s.customer_id,
    c.state AS customer_state,
    LOWER(TRIM(s.order_status)) AS order_status,
    s.order_purchase_timestamp,
    EXTRACT(YEAR FROM s.order_purchase_timestamp) * 100
      + EXTRACT(MONTH FROM s.order_purchase_timestamp) AS purchase_yyyymm,
    s.order_approved_at AS approved_at,
    s.order_delivered_carrier_date AS delivered_carrier_at,
    s.order_delivered_customer_date AS delivered_customer_at,
    s.order_estimated_delivery_date AS estimated_delivery_at,
    TIMESTAMP_DIFF(s.order_delivered_customer_date, s.order_purchase_timestamp, DAY) AS delivery_days,
    CASE WHEN s.order_delivered_customer_date IS NULL THEN NULL
         WHEN s.order_delivered_customer_date > s.order_estimated_delivery_date THEN 1
         ELSE 0 END AS is_late
  FROM `uas-dwh-olist-516715.bronze.orders_staging` s
  LEFT JOIN `uas-dwh-olist-516715.silver.customers` c
    ON s.customer_id = c.customer_id
  WHERE s.order_id IS NOT NULL
    AND s.order_purchase_timestamp IS NOT NULL
  QUALIFY ROW_NUMBER() OVER (PARTITION BY s.order_id ORDER BY s.ingested_at DESC) = 1
)
SELECT * FROM stg
UNION ALL
SELECT t.*
FROM `uas-dwh-olist-516715.silver.orders` t
WHERE NOT EXISTS (SELECT 1 FROM stg WHERE stg.order_id = t.order_id);

-- Sesudah: diharapkan 99441 baris, 99441 order unik, 0 duplikat
SELECT COUNT(*) AS baris_sesudah, COUNT(DISTINCT order_id) AS order_unik,
       COUNT(*) - COUNT(DISTINCT order_id) AS duplikat
FROM `uas-dwh-olist-516715.silver.orders`;

-- Semua order staging selaras di silver (termasuk 25 order yang berubah)
SELECT COUNT(*) AS total_staging,
       COUNTIF(t.order_status = LOWER(TRIM(s.order_status))
         AND t.delivered_customer_at IS NOT DISTINCT FROM s.order_delivered_customer_date) AS sinkron
FROM `uas-dwh-olist-516715.silver.orders` t
JOIN `uas-dwh-olist-516715.bronze.orders_staging` s USING (order_id);

-- Hasil:
--   Run 1: 88605 -> 99441 baris (10836 order baru masuk, 25 order diperbarui), 0 duplikat
--   Run 2: tetap 99441 baris, 0 duplikat (idempoten); 10861/10861 order staging sinkron