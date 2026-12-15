
-- Tabel pembanding tanpa partisi/cluster
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.orders_noopt` AS
SELECT * FROM `uas-dwh-olist-516715.silver.orders`;

-- Query A1: tanpa optimasi (filter bulan)
SELECT customer_state, order_status, COUNT(*) AS n_order
FROM `uas-dwh-olist-516715.silver.orders_noopt`
WHERE purchase_yyyymm = 201711
GROUP BY customer_state, order_status;

-- Query A2: dengan partisi + cluster (filter bulan)
SELECT customer_state, order_status, COUNT(*) AS n_order
FROM `uas-dwh-olist-516715.silver.orders`
WHERE purchase_yyyymm = 201711
GROUP BY customer_state, order_status;

-- Query B1: tanpa optimasi (filter bulan + state)
SELECT order_status, COUNT(*) AS n_order
FROM `uas-dwh-olist-516715.silver.orders_noopt`
WHERE purchase_yyyymm = 201711 AND customer_state = 'SP'
GROUP BY order_status;

-- Query B2: dengan partisi + cluster (filter bulan + state)
SELECT order_status, COUNT(*) AS n_order
FROM `uas-dwh-olist-516715.silver.orders`
WHERE purchase_yyyymm = 201711 AND customer_state = 'SP'
GROUP BY order_status;

-- Hasil (Job information):
--   A1 noopt : 1,94 MB   | billed 10 MB
--   A2 opt   : 151,59 KB | billed 10 MB   (hemat ~92%)
--   B1 noopt : 1,94 MB   | billed 10 MB
--   B2 opt   : 151,59 KB | billed 10 MB   (hemat ~92%)
-- Catatan: efek cluster tidak tampak karena satu partisi hanya ~150 KB.
-- Partisi integer dipakai karena Sandbox menghapus partisi tanggal setelah 60 hari.