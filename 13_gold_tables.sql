-- 10_gold_tables.sql | Tahap 6.1-6.2

-- 6.1a Penjualan per negara bagian per bulan
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.gold.sales_by_state_month` AS
SELECT
  o.customer_state,
  o.purchase_yyyymm,
  COUNT(DISTINCT o.order_id) AS n_order,
  ROUND(SUM(i.price), 2)     AS omzet
FROM `uas-dwh-olist-516715.silver.orders` o
JOIN `uas-dwh-olist-516715.silver.order_items` i ON o.order_id = i.order_id
WHERE o.order_status = 'delivered'
GROUP BY o.customer_state, o.purchase_yyyymm;

-- 6.1b Performa seller
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.gold.seller_performance` AS
WITH so AS (
  SELECT i.seller_id, o.order_id, SUM(i.price) AS omzet, ANY_VALUE(o.is_late) AS is_late
  FROM `uas-dwh-olist-516715.silver.order_items` i
  JOIN `uas-dwh-olist-516715.silver.orders` o ON i.order_id = o.order_id
  WHERE o.order_status = 'delivered'
  GROUP BY i.seller_id, o.order_id
)
SELECT
  so.seller_id,
  s.state AS seller_state,
  COUNT(*) AS n_order,
  ROUND(SUM(so.omzet), 2) AS omzet,
  ROUND(AVG(r.review_score), 2) AS avg_review,
  ROUND(AVG(so.is_late), 3) AS late_rate
FROM so
JOIN `uas-dwh-olist-516715.silver.sellers` s ON so.seller_id = s.seller_id
LEFT JOIN `uas-dwh-olist-516715.silver.order_reviews` r ON so.order_id = r.order_id
GROUP BY so.seller_id, s.state;

-- 6.2 Tabel fitur (review_score hanya dipakai untuk label)
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.gold.fitur_review` AS
WITH it AS (
  SELECT order_id, COUNT(*) AS n_items, SUM(price) AS total_price, SUM(freight_value) AS total_freight
  FROM `uas-dwh-olist-516715.silver.order_items`
  GROUP BY order_id
)
SELECT
  o.order_id,
  DATE(o.order_purchase_timestamp) AS tgl_beli,
  o.customer_state,
  it.n_items,
  it.total_price,
  it.total_freight,
  p.payment_total,
  p.max_installments,
  o.delivery_days,
  o.is_late,
  IF(r.review_score >= 4, 1, 0) AS label_puas
FROM `uas-dwh-olist-516715.silver.orders` o
JOIN it ON o.order_id = it.order_id
JOIN `uas-dwh-olist-516715.silver.order_payments` p ON o.order_id = p.order_id
JOIN `uas-dwh-olist-516715.silver.order_reviews` r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.delivery_days IS NOT NULL;

-- Cek sebaran tanggal & label (buat tentukan batas train/test)
SELECT
  FORMAT_DATE('%Y-%m', tgl_beli) AS bulan,
  COUNT(*) AS n,
  ROUND(AVG(label_puas), 3) AS rasio_puas
FROM `uas-dwh-olist-516715.gold.fitur_review`
GROUP BY bulan ORDER BY bulan;
